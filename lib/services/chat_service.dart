import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:uno/core/api/api_service.dart';

class ChatService {
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  ChatService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ApiService _apiService = ApiService();

  String? _currentBackendUserId;
  String? _currentFirebaseUid; // NOVO: guardar o UID do Firebase
  bool _isInitialized = false;

  // ============================================================
  // INICIALIZAÇÃO - ATRIBUINDO UM UID
  // ============================================================

  /// Inicializar - atribui um UID único para o usuário no Firestore
  Future<bool> init(String backendUserId) async {
    if (_isInitialized && _currentBackendUserId == backendUserId) {
      debugPrint('✅ ChatService já inicializado para: $backendUserId');
      return true;
    }

    try {
      debugPrint(
        '🔄 Inicializando ChatService para backend_id: $backendUserId',
      );
      _currentBackendUserId = backendUserId;

      // 1. Verificar se o usuário já tem um UID no Firestore
      final existingUser = await _getUserByBackendId(backendUserId);

      if (existingUser != null) {
        // Usuário já existe, usar o UID existente
        _currentFirebaseUid = existingUser['firebase_uid'];
        debugPrint('✅ Usuário já possui UID: $_currentFirebaseUid');
      } else {
        // 2. Criar um novo UID único para o usuário
        _currentFirebaseUid = _generateUid(backendUserId);

        // 3. Salvar o mapeamento no Firestore
        await _firestore.collection('usuarios').doc(_currentFirebaseUid).set({
          'backend_user_id': backendUserId,
          'firebase_uid': _currentFirebaseUid,
          'nome': await _getUserNome(backendUserId),
          'criado_em': FieldValue.serverTimestamp(),
          'ultimo_acesso': FieldValue.serverTimestamp(),
        });

        debugPrint(
          '✅ Novo UID criado: $_currentFirebaseUid para backend_id: $backendUserId',
        );
      }

      _isInitialized = true;
      debugPrint('✅ ChatService inicializado com sucesso!');
      return true;
    } catch (e) {
      debugPrint('❌ Erro ao inicializar ChatService: $e');
      _isInitialized = false;
      return false;
    }
  }

  /// Gerar um UID único baseado no backend_user_id
  String _generateUid(String backendUserId) {
    // Opção 1: Usar o próprio backend_user_id como UID (mais simples)
    return backendUserId;

    // Opção 2: Criar um hash único (se preferir)
    // import 'dart:convert';
    // final bytes = utf8.encode(backendUserId);
    // return base64Url.encode(bytes).replaceAll('=', '');
  }

  /// Buscar usuário pelo backend_id no Firestore
  Future<Map<String, dynamic>?> _getUserByBackendId(
    String backendUserId,
  ) async {
    try {
      final query = await _firestore
          .collection('usuarios')
          .where('backend_user_id', isEqualTo: backendUserId)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        return query.docs.first.data();
      }
      return null;
    } catch (e) {
      debugPrint('❌ Erro ao buscar usuário: $e');
      return null;
    }
  }

  /// Buscar nome do usuário no backend
  Future<String> _getUserNome(String backendUserId) async {
    try {
      final userData = await _apiService.getUserById(backendUserId);
      return userData?['full_name'] ?? userData?['name'] ?? 'Usuário';
    } catch (e) {
      return 'Usuário';
    }
  }

  /// Aguardar inicialização
  Future<bool> waitForInitialization({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    if (_isInitialized) return true;

    final startTime = DateTime.now();
    while (!_isInitialized) {
      if (DateTime.now().difference(startTime) > timeout) return false;
      await Future.delayed(const Duration(milliseconds: 100));
    }
    return true;
  }

  bool get isInitialized => _isInitialized;
  String? getCurrentBackendUserId() => _currentBackendUserId;
  String? getCurrentFirebaseUid() => _currentFirebaseUid; // NOVO

  void reset() {
    _currentBackendUserId = null;
    _currentFirebaseUid = null;
    _isInitialized = false;
  }

  // ============================================================
  // CONVERSAS - USANDO O UID
  // ============================================================

  /// Obter todas as conversas do usuário atual
  Stream<QuerySnapshot> getConversations() {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado.');
    }

    return _firestore
        .collection('conversas')
        .where('participantes_uids', arrayContains: _currentFirebaseUid)
        .orderBy('ultima_atualizacao', descending: true)
        .snapshots();
  }

  /// Criar nova conversa com outro usuário
  Future<String?> createConversation({
    required String outroBackendUserId,
    required String outroUsuarioNome,
  }) async {
    if (!_isInitialized) return null;

    try {
      // Buscar o UID do outro usuário
      final outroUid = await _getFirebaseUidByBackendId(outroBackendUserId);
      if (outroUid == null) {
        debugPrint('⚠️ Usuário $outroBackendUserId não tem UID');
        return null;
      }

      // Verificar se já existe conversa
      final existingConversation = await _checkExistingConversation(outroUid);
      if (existingConversation != null) return existingConversation;

      final userData = await _apiService.getUserData();
      final meuNome = userData?['person']?['full_name'] ?? 'Eu';

      final doc = await _firestore.collection('conversas').add({
        'participantes_uids': [_currentFirebaseUid, outroUid],
        'participantes_backend_ids': [
          _currentBackendUserId,
          outroBackendUserId,
        ],
        'participantes_nomes': {
          _currentFirebaseUid: meuNome,
          outroUid: outroUsuarioNome,
        },
        'ultima_mensagem': '',
        'ultima_atualizacao': FieldValue.serverTimestamp(),
        'criado_em': FieldValue.serverTimestamp(),
        'criado_por': _currentFirebaseUid,
      });

      debugPrint('✅ Conversa criada: ${doc.id}');
      return doc.id;
    } catch (e) {
      debugPrint('❌ Erro ao criar conversa: $e');
      return null;
    }
  }

  /// Verificar se já existe conversa
  Future<String?> _checkExistingConversation(String outroUid) async {
    final query = await _firestore
        .collection('conversas')
        .where('participantes_uids', arrayContains: _currentFirebaseUid)
        .get();

    for (var doc in query.docs) {
      final participantes = List<String>.from(doc['participantes_uids']);
      if (participantes.contains(outroUid)) {
        return doc.id;
      }
    }
    return null;
  }

  /// Buscar UID do Firebase pelo backend_id
  Future<String?> _getFirebaseUidByBackendId(String backendUserId) async {
    try {
      final query = await _firestore
          .collection('usuarios')
          .where('backend_user_id', isEqualTo: backendUserId)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        return query.docs.first.id; // O ID do documento é o UID
      }

      // Se não existe, criar um novo UID para esse usuário
      final novoUid = _generateUid(backendUserId);
      await _firestore.collection('usuarios').doc(novoUid).set({
        'backend_user_id': backendUserId,
        'firebase_uid': novoUid,
        'criado_em': FieldValue.serverTimestamp(),
      });
      return novoUid;
    } catch (e) {
      debugPrint('❌ Erro ao buscar UID: $e');
      return null;
    }
  }

  // ============================================================
  // MENSAGENS
  // ============================================================

  /// Obter mensagens de uma conversa
  Stream<QuerySnapshot> getMessages(String conversaId) {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado.');
    }

    return _firestore
        .collection('conversas')
        .doc(conversaId)
        .collection('mensagens')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  /// Enviar mensagem de texto
  Future<bool> sendMessage({
    required String conversaId,
    required String texto,
  }) async {
    if (!_isInitialized) return false;
    if (texto.trim().isEmpty) return false;

    try {
      await _firestore
          .collection('conversas')
          .doc(conversaId)
          .collection('mensagens')
          .add({
            'texto': texto,
            'remetente_uid': _currentFirebaseUid,
            'remetente_backend_id': _currentBackendUserId,
            'timestamp': FieldValue.serverTimestamp(),
            'lida': false,
            'tipo': 'texto',
          });

      await _firestore.collection('conversas').doc(conversaId).update({
        'ultima_mensagem': texto,
        'ultima_atualizacao': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      debugPrint('❌ Erro ao enviar mensagem: $e');
      return false;
    }
  }

  /// Marcar mensagens como lidas
  Future<void> markMessagesAsRead(String conversaId) async {
    if (!_isInitialized) return;

    try {
      final messages = await _firestore
          .collection('conversas')
          .doc(conversaId)
          .collection('mensagens')
          .where('remetente_uid', isNotEqualTo: _currentFirebaseUid)
          .where('lida', isEqualTo: false)
          .get();

      for (var doc in messages.docs) {
        await doc.reference.update({'lida': true});
      }
    } catch (e) {
      debugPrint('❌ Erro ao marcar como lidas: $e');
    }
  }

  /// Contar não lidas
  Future<int> getUnreadCount(String conversaId) async {
    if (!_isInitialized) return 0;

    try {
      final messages = await _firestore
          .collection('conversas')
          .doc(conversaId)
          .collection('mensagens')
          .where('remetente_uid', isNotEqualTo: _currentFirebaseUid)
          .where('lida', isEqualTo: false)
          .get();

      return messages.docs.length;
    } catch (e) {
      debugPrint('❌ Erro ao contar não lidas: $e');
      return 0;
    }
  }

  // ============================================================
  // BUSCA DE USUÁRIOS
  // ============================================================
  // chat_service.dart
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado.');
    }

    if (query.isEmpty) return [];

    try {
      // Chama o método do ApiService
      final users = await _apiService.searchUsers(query);

      // Mapeia os dados para o formato esperado pela tela
      return users.map((user) {
        return {
          'backend_user_id': user['id']?.toString() ?? '',
          'nome': user['full_name'] ?? user['name'] ?? 'Usuário',
          'email': user['email'] ?? '',
          'avatar': user['avatar'] ?? '',
        };
      }).toList();
    } catch (e) {
      debugPrint('❌ Erro ao buscar usuários: $e');
      return [];
    }
  }

  // ============================================================
  // SOLICITAÇÕES
  // ============================================================

  /// Enviar solicitação de conversa
  Future<bool> sendChatRequest({
    required String toBackendUserId,
    required String toUserNome,
    required String mensagemInicial,
  }) async {
    if (!_isInitialized) return false;

    try {
      final userData = await _apiService.getUserData();
      final meuNome = userData?['person']?['full_name'] ?? 'Usuário';

      await _firestore.collection('solicitacoes_chat').add({
        'remetente_uid': _currentFirebaseUid,
        'remetente_backend_id': _currentBackendUserId,
        'remetente_nome': meuNome,
        'destinatario_backend_id': toBackendUserId,
        'destinatario_nome': toUserNome,
        'mensagem_inicial': mensagemInicial,
        'status': 'pendente',
        'criado_em': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      debugPrint('❌ Erro ao enviar solicitação: $e');
      return false;
    }
  }

  /// Obter solicitações pendentes
  Stream<QuerySnapshot> getPendingChatRequests() {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado.');
    }

    return _firestore
        .collection('solicitacoes_chat')
        .where('destinatario_backend_id', isEqualTo: _currentBackendUserId)
        .where('status', isEqualTo: 'pendente')
        .orderBy('criado_em', descending: true)
        .snapshots();
  }

  /// Aceitar solicitação
  Future<String?> acceptChatRequest(String solicitacaoId) async {
    if (!_isInitialized) return null;

    try {
      final solicitacaoDoc = await _firestore
          .collection('solicitacoes_chat')
          .doc(solicitacaoId)
          .get();

      if (!solicitacaoDoc.exists) return null;

      final data = solicitacaoDoc.data()!;

      await _firestore
          .collection('solicitacoes_chat')
          .doc(solicitacaoId)
          .update({
            'status': 'aceito',
            'aceito_em': FieldValue.serverTimestamp(),
          });

      final conversaId = await createConversation(
        outroBackendUserId: data['remetente_backend_id'],
        outroUsuarioNome: data['remetente_nome'],
      );

      if (conversaId != null && data['mensagem_inicial'].isNotEmpty) {
        await sendMessage(
          conversaId: conversaId,
          texto: data['mensagem_inicial'],
        );
      }

      return conversaId;
    } catch (e) {
      debugPrint('❌ Erro ao aceitar solicitação: $e');
      return null;
    }
  }

  /// Recusar solicitação
  Future<bool> declineChatRequest(String solicitacaoId) async {
    if (!_isInitialized) return false;

    try {
      await _firestore
          .collection('solicitacoes_chat')
          .doc(solicitacaoId)
          .update({
            'status': 'recusado',
            'recusado_em': FieldValue.serverTimestamp(),
          });
      return true;
    } catch (e) {
      debugPrint('❌ Erro ao recusar solicitação: $e');
      return false;
    }
  }

  // ============================================================
  // UTILITÁRIOS
  // ============================================================

  String formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return '';
    final date = timestamp.toDate();
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) return '${difference.inDays}d';
    if (difference.inHours > 0) return '${difference.inHours}h';
    if (difference.inMinutes > 0) return '${difference.inMinutes}m';
    return 'agora';
  }

  String formatTime(dynamic timestamp) {
    if (timestamp == null) return '';

    DateTime date;
    if (timestamp is Timestamp) {
      date = timestamp.toDate();
    } else if (timestamp is DateTime) {
      date = timestamp;
    } else {
      return '';
    }

    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String getParticipantName(
    Map<String, dynamic> conversaData,
    String currentUid,
  ) {
    final participantesNomes =
        conversaData['participantes_nomes'] as Map<String, dynamic>;
    for (var entry in participantesNomes.entries) {
      if (entry.key != currentUid) return entry.value;
    }
    return 'Usuário';
  }
}
