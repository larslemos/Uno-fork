import 'dart:async';
import 'dart:convert';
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
  String? _currentFirebaseUid;
  bool _isInitialized = false;

  static const String _usersCollection = 'usuarios_mensagens';

  Future<String> getUserNameByBackendId(String backendUserId) async {
    try {
      final query = await _firestore
          .collection('usuarios_mensagens')
          .where('backend_user_id', isEqualTo: backendUserId)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        return query.docs.first.data()['nome'] ?? 'Usuário';
      }

      return 'Usuário';
    } catch (e) {
      debugPrint('Erro ao buscar nome: $e');
      return 'Usuário';
    }
  }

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

      final userData = await _apiService.getUserData();
      final profile = _extractUserProfile(userData, fallbackId: backendUserId);
      _currentFirebaseUid = _generateUid(backendUserId);

      await _upsertMessagingUser(profile);

      _isInitialized = true;
      debugPrint('✅ ChatService inicializado com sucesso!');
      return true;
    } catch (e) {
      debugPrint('❌ Erro ao inicializar ChatService: $e');
      _isInitialized = false;
      return false;
    }
  }

  /// Inicializa o chat usando os dados do usuário já autenticado no app.
  Future<bool> initFromStoredUser() async {
    final userData = await _apiService.getUserData();
    final backendUserId = _extractBackendUserId(userData);
    if (backendUserId == null || backendUserId.isEmpty) {
      debugPrint('⚠️ Não foi possível inicializar chat: usuário sem ID');
      return false;
    }
    return init(backendUserId);
  }

  /// Garante que o chat está inicializado para o usuário autenticado atual.
  ///
  /// O ChatService é singleton; ao trocar de conta sem reiniciar o app, ele pode
  /// ainda estar apontando para o usuário anterior. Este método evita reutilizar
  /// esse estado antigo.
  Future<bool> ensureInitializedForStoredUser() async {
    final userData = await _apiService.getUserData();
    final backendUserId = _extractBackendUserId(userData);
    if (backendUserId == null || backendUserId.isEmpty) {
      debugPrint('⚠️ ChatService sem usuário autenticado para inicializar');
      reset();
      return false;
    }

    if (_isInitialized && _currentBackendUserId == backendUserId) {
      return true;
    }

    return init(backendUserId);
  }

  /// Gerar um UID próprio para mensagens sem expor diretamente o ID do backend.
  String _generateUid(String backendUserId) {
    final encoded = base64Url.encode(utf8.encode(backendUserId));
    return 'msg_${encoded.replaceAll('=', '')}';
  }

  Future<void> _upsertMessagingUser(Map<String, String> profile) async {
    final uid = _currentFirebaseUid;
    if (uid == null) return;

    try {
      await _firestore.collection(_usersCollection).doc(uid).set({
        'backend_user_id': profile['backend_user_id'],
        'firebase_uid': uid,
        'nome': profile['nome'],
        'nome_lower': profile['nome']!.toLowerCase(),
        'email': profile['email'],
        'email_lower': profile['email']!.toLowerCase(),
        'avatar': profile['avatar'],
        'ativo': true,
        'criado_em': FieldValue.serverTimestamp(),
        'ultimo_acesso': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint('✅ Perfil de mensagens pronto: $uid');
    } on FirebaseException catch (e) {
      debugPrint(
        '❌ Firestore bloqueou o perfil de mensagens (${e.code}): ${e.message}. Como não vamos usar Firebase Auth, confirme as regras do Firestore.',
      );
      rethrow;
    }
  }

  String? _extractBackendUserId(Map<String, dynamic>? userData) {
    if (userData == null) return null;

    final user = userData['user'];
    if (user is Map && user['id'] != null) return user['id'].toString();

    final person = userData['person'];
    if (person is Map && person['id'] != null) return person['id'].toString();

    return userData['id']?.toString();
  }

  Map<String, String> _extractUserProfile(
    Map<String, dynamic>? userData, {
    required String fallbackId,
  }) {
    final user = userData?['user'] is Map
        ? Map<String, dynamic>.from(userData!['user'])
        : <String, dynamic>{};
    final person = userData?['person'] is Map
        ? Map<String, dynamic>.from(userData!['person'])
        : <String, dynamic>{};

    final nome =
        person['full_name'] ??
        person['name'] ??
        user['full_name'] ??
        user['name'] ??
        userData?['full_name'] ??
        userData?['name'] ??
        'Usuário';
    final email = user['email'] ?? person['email'] ?? userData?['email'] ?? '';
    final avatar =
        user['avatar'] ?? person['avatar'] ?? userData?['avatar'] ?? '';

    return {
      'backend_user_id': fallbackId,
      'nome': nome.toString(),
      'email': email.toString(),
      'avatar': avatar.toString(),
    };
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
  String? getCurrentFirebaseUid() => _currentFirebaseUid;

  bool isConversationForCurrentUser(Map<String, dynamic> conversaData) {
    if (!_isInitialized) return false;

    final currentUid = _currentFirebaseUid;
    final currentBackendId = _currentBackendUserId;
    if (currentUid == null || currentBackendId == null) return false;

    final participantesUids = _stringListFrom(
      conversaData['participantes_uids'],
    );
    final participantesBackendIds = _stringListFrom(
      conversaData['participantes_backend_ids'],
    );
    final participantesNomes = conversaData['participantes_nomes'];

    return participantesUids.contains(currentUid) ||
        participantesBackendIds.contains(currentBackendId) ||
        (participantesNomes is Map &&
            participantesNomes.containsKey(currentUid));
  }

  List<String> _stringListFrom(dynamic value) {
    if (value is Iterable) {
      return value
          .map((item) => item?.toString() ?? '')
          .where((item) => item.isNotEmpty)
          .toList();
    }
    return const [];
  }

  Future<bool> _canAccessConversation(String conversaId) async {
    if (!_isInitialized) return false;

    final doc = await _firestore.collection('conversas').doc(conversaId).get();
    final data = doc.data();
    if (!doc.exists || data == null) return false;

    return isConversationForCurrentUser(data);
  }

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
      final meuNome = _extractUserProfile(
        userData,
        fallbackId: _currentBackendUserId ?? '',
      )['nome'];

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
          .collection(_usersCollection)
          .where('backend_user_id', isEqualTo: backendUserId)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        return query.docs.first.id; // O ID do documento é o UID
      }

      return null;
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
        .snapshots()
        .asyncExpand((conversaDoc) {
          final data = conversaDoc.data();
          if (!conversaDoc.exists ||
              data == null ||
              !isConversationForCurrentUser(data)) {
            debugPrint('⚠️ Acesso negado às mensagens da conversa $conversaId');
            return Stream<QuerySnapshot>.error(
              Exception('Não tem acesso a esta conversa.'),
            );
          }

          return conversaDoc.reference
              .collection('mensagens')
              .orderBy('timestamp', descending: true)
              .snapshots();
        });
  }

  /// Enviar mensagem de texto
  Future<bool> sendMessage({
    required String conversaId,
    required String texto,
  }) async {
    if (!_isInitialized) return false;
    if (texto.trim().isEmpty) return false;

    try {
      final canAccess = await _canAccessConversation(conversaId);
      if (!canAccess) {
        debugPrint('⚠️ Envio bloqueado: usuário fora da conversa $conversaId');
        return false;
      }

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
        'ultima_remetente_uid': _currentFirebaseUid,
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
      final canAccess = await _canAccessConversation(conversaId);
      if (!canAccess) {
        debugPrint(
          '⚠️ Leitura bloqueada: usuário fora da conversa $conversaId',
        );
        return;
      }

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
      final canAccess = await _canAccessConversation(conversaId);
      if (!canAccess) return 0;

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

  /// Contar todas as mensagens não lidas do usuário atual.
  Stream<int> getTotalUnreadCount() {
    if (!_isInitialized) {
      return Stream<int>.value(0);
    }

    return getConversations().asyncMap((snapshot) async {
      var total = 0;
      for (final conversa in snapshot.docs) {
        total += await getUnreadCount(conversa.id);
      }
      return total;
    });
  }

  // ============================================================
  // BUSCA DE USUÁRIOS
  // ============================================================
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado.');
    }

    try {
      final text = query.trim().toLowerCase();
      final docs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];

      if (text.isEmpty) {
        final snapshot = await _firestore
            .collection(_usersCollection)
            .limit(50)
            .get();
        docs.addAll(snapshot.docs);
      } else {
        final byName = await _firestore
            .collection(_usersCollection)
            .orderBy('nome_lower')
            .startAt([text])
            .endAt(['$text\uf8ff'])
            .limit(25)
            .get();

        final byEmail = await _firestore
            .collection(_usersCollection)
            .orderBy('email_lower')
            .startAt([text])
            .endAt(['$text\uf8ff'])
            .limit(25)
            .get();

        docs.addAll(byName.docs);
        docs.addAll(byEmail.docs);
      }

      final unique = <String, Map<String, dynamic>>{};
      for (final doc in docs) {
        if (doc.id == _currentFirebaseUid) continue;
        final data = doc.data();
        if (data['ativo'] == false) continue;
        unique[doc.id] = {
          'backend_user_id': data['backend_user_id']?.toString() ?? '',
          'firebase_uid': doc.id,
          'nome': data['nome']?.toString() ?? 'Usuário',
          'email': data['email']?.toString() ?? '',
          'avatar': data['avatar']?.toString() ?? '',
        };
      }

      final users = unique.values.toList()
        ..sort((a, b) => a['nome'].toString().compareTo(b['nome'].toString()));
      return users;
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
  }) async {
    if (!_isInitialized) return false;

    try {
      final userData = await _apiService.getUserData();
      final meuNome = _extractUserProfile(
        userData,
        fallbackId: _currentBackendUserId ?? '',
      )['nome'];
      final toUid = await _getFirebaseUidByBackendId(toBackendUserId);
      if (toUid == null) {
        debugPrint('⚠️ Destinatário sem perfil de mensagens: $toBackendUserId');
        return false;
      }

      final existingConversation = await _checkExistingConversation(toUid);
      if (existingConversation != null) {
        debugPrint('ℹ️ Conversa já existe com $toBackendUserId');
        return true;
      }

      final existingRequest = await _findPendingRequestWith(toUid);
      if (existingRequest != null) {
        debugPrint('ℹ️ Pedido pendente já existe com $toBackendUserId');
        return true;
      }

      await _firestore.collection('solicitacoes_chat').add({
        'remetente_uid': _currentFirebaseUid,
        'remetente_backend_id': _currentBackendUserId,
        'remetente_nome': meuNome,
        'destinatario_uid': toUid,
        'destinatario_backend_id': toBackendUserId,
        'destinatario_nome': toUserNome,
        'status': 'pendente',
        'criado_em': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      debugPrint('❌ Erro ao enviar solicitação: $e');
      return false;
    }
  }

  Future<String?> _findPendingRequestWith(String outroUid) async {
    final sent = await _firestore
        .collection('solicitacoes_chat')
        .where('remetente_uid', isEqualTo: _currentFirebaseUid)
        .where('destinatario_uid', isEqualTo: outroUid)
        .where('status', isEqualTo: 'pendente')
        .limit(1)
        .get();
    if (sent.docs.isNotEmpty) return sent.docs.first.id;

    final received = await _firestore
        .collection('solicitacoes_chat')
        .where('remetente_uid', isEqualTo: outroUid)
        .where('destinatario_uid', isEqualTo: _currentFirebaseUid)
        .where('status', isEqualTo: 'pendente')
        .limit(1)
        .get();
    if (received.docs.isNotEmpty) return received.docs.first.id;

    return null;
  }

  /// Obter solicitações pendentes
  Stream<QuerySnapshot> getPendingChatRequests() {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado.');
    }

    return _firestore
        .collection('solicitacoes_chat')
        .where('destinatario_uid', isEqualTo: _currentFirebaseUid)
        .where('status', isEqualTo: 'pendente')
        .orderBy('criado_em', descending: true)
        .snapshots();
  }

  /// Obter solicitações enviadas e ainda pendentes
  Stream<QuerySnapshot> getSentPendingChatRequests() {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado.');
    }

    return _firestore
        .collection('solicitacoes_chat')
        .where('remetente_uid', isEqualTo: _currentFirebaseUid)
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
      if (data['destinatario_uid'] != _currentFirebaseUid ||
          data['status'] != 'pendente') {
        debugPrint('⚠️ Aceite bloqueado: pedido não pertence ao usuário atual');
        return null;
      }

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
      final solicitacaoDoc = await _firestore
          .collection('solicitacoes_chat')
          .doc(solicitacaoId)
          .get();

      final data = solicitacaoDoc.data();
      if (!solicitacaoDoc.exists ||
          data == null ||
          data['destinatario_uid'] != _currentFirebaseUid ||
          data['status'] != 'pendente') {
        debugPrint('⚠️ Recusa bloqueada: pedido não pertence ao usuário atual');
        return false;
      }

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
