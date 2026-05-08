import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uno/core/api/api_service.dart';

class ChatService {
  // Singleton pattern
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  ChatService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ApiService _apiService = ApiService();

  String? _currentBackendUserId;
  bool _isInitialized = false;

  // ============================================================
  // INICIALIZAÇÃO
  // ============================================================

  /// Inicializar o chat com o ID do usuário do backend
  Future<bool> init(String backendUserId) async {
    if (_isInitialized && _currentBackendUserId == backendUserId) {
      print('✅ ChatService já inicializado para usuário: $backendUserId');
      return true;
    }

    try {
      print('🔄 Inicializando ChatService para: $backendUserId');
      _currentBackendUserId = backendUserId;

      // Fazer login anônimo no Firebase
      UserCredential result;
      if (_auth.currentUser == null) {
        result = await _auth.signInAnonymously();
      } else {
        result = await _auth.signInAnonymously();
      }

      // Salvar relação entre backend ID e Firebase UID
      await _firestore.collection('usuarios').doc(result.user!.uid).set({
        'backend_user_id': backendUserId,
        'ultimo_acesso': FieldValue.serverTimestamp(),
        'app_version': '1.0.0',
      }, SetOptions(merge: true));

      _isInitialized = true;
      print(
        '✅ ChatService inicializado: backend_id=$backendUserId, firebase_uid=${result.user!.uid}',
      );
      return true;
    } catch (e) {
      print('❌ Erro ao inicializar ChatService: $e');
      _isInitialized = false;
      return false;
    }
  }

  /// Verificar se está inicializado
  bool get isInitialized => _isInitialized;

  /// Obter ID do backend do usuário atual
  String? getCurrentBackendUserId() => _currentBackendUserId;

  /// Obter Firebase User
  User? getFirebaseUser() => _auth.currentUser;

  /// Resetar inicialização (usar quando fizer logout)
  void reset() {
    _currentBackendUserId = null;
    _isInitialized = false;
    print('🔄 ChatService resetado');
  }

  // ============================================================
  // CONVERSAS
  // ============================================================

  /// Obter todas as conversas do usuário atual
  Stream<QuerySnapshot> getConversations() {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado. Chame init() primeiro.');
    }

    return _firestore
        .collection('conversas')
        .where(
          'participantes_backend_ids',
          arrayContains: _currentBackendUserId,
        )
        .orderBy('ultima_atualizacao', descending: true)
        .snapshots();
  }

  /// Criar nova conversa com outro usuário
  Future<String?> createConversation({
    required String outroBackendUserId,
    required String outroUsuarioNome,
  }) async {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado. Chame init() primeiro.');
    }

    try {
      final outroFirebaseUid = await _getFirebaseUidByBackendId(
        outroBackendUserId,
      );
      if (outroFirebaseUid == null) {
        print('⚠️ Usuário $outroBackendUserId não tem Firebase configurado');
        return null;
      }

      final meuFirebaseUid = _auth.currentUser!.uid;

      final existingConversation = await _checkExistingConversation(
        outroBackendUserId,
      );
      if (existingConversation != null) {
        return existingConversation;
      }

      final userData = await _apiService.getUserData();
      final meuNome = userData?['person']?['full_name'] ?? 'Eu';

      final doc = await _firestore.collection('conversas').add({
        'participantes_backend_ids': [
          _currentBackendUserId,
          outroBackendUserId,
        ],
        'participantes_firebase_uids': [meuFirebaseUid, outroFirebaseUid],
        'participantes_nomes': {
          _currentBackendUserId: meuNome,
          outroBackendUserId: outroUsuarioNome,
        },
        'ultima_mensagem': '',
        'ultima_atualizacao': FieldValue.serverTimestamp(),
        'criado_em': FieldValue.serverTimestamp(),
        'criado_por': _currentBackendUserId,
      });

      print('✅ Conversa criada: ${doc.id}');
      return doc.id;
    } catch (e) {
      print('❌ Erro ao criar conversa: $e');
      return null;
    }
  }

  /// Verificar se já existe conversa entre os dois usuários
  Future<String?> _checkExistingConversation(String outroBackendUserId) async {
    final query = await _firestore
        .collection('conversas')
        .where(
          'participantes_backend_ids',
          arrayContains: _currentBackendUserId,
        )
        .get();

    for (var doc in query.docs) {
      final participantes = List<String>.from(doc['participantes_backend_ids']);
      if (participantes.contains(outroBackendUserId)) {
        return doc.id;
      }
    }
    return null;
  }

  /// Buscar Firebase UID a partir do ID do backend
  Future<String?> _getFirebaseUidByBackendId(String backendUserId) async {
    try {
      final query = await _firestore
          .collection('usuarios')
          .where('backend_user_id', isEqualTo: backendUserId)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        return query.docs.first.id;
      }
      return null;
    } catch (e) {
      print('❌ Erro ao buscar Firebase UID: $e');
      return null;
    }
  }

  // ============================================================
  // MENSAGENS
  // ============================================================

  /// Obter mensagens de uma conversa (em tempo real)
  Stream<QuerySnapshot> getMessages(String conversaId) {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado. Chame init() primeiro.');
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
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado. Chame init() primeiro.');
    }

    if (texto.trim().isEmpty) return false;

    try {
      final meuFirebaseUid = _auth.currentUser!.uid;

      await _firestore
          .collection('conversas')
          .doc(conversaId)
          .collection('mensagens')
          .add({
            'texto': texto,
            'remetente_id': meuFirebaseUid,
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
      print('❌ Erro ao enviar mensagem: $e');
      return false;
    }
  }

  /// Enviar mensagem de áudio
  Future<bool> sendAudioMessage({
    required String conversaId,
    required String audioUrl,
    required int duration,
  }) async {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado. Chame init() primeiro.');
    }

    try {
      final meuFirebaseUid = _auth.currentUser!.uid;

      await _firestore
          .collection('conversas')
          .doc(conversaId)
          .collection('mensagens')
          .add({
            'audio_url': audioUrl,
            'duracao': duration,
            'remetente_id': meuFirebaseUid,
            'remetente_backend_id': _currentBackendUserId,
            'timestamp': FieldValue.serverTimestamp(),
            'lida': false,
            'tipo': 'audio',
          });

      await _firestore.collection('conversas').doc(conversaId).update({
        'ultima_mensagem': '🎤 Áudio de voz',
        'ultima_atualizacao': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      print('❌ Erro ao enviar áudio: $e');
      return false;
    }
  }

  /// Enviar imagem
  Future<bool> sendImageMessage({
    required String conversaId,
    required String imageUrl,
  }) async {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado. Chame init() primeiro.');
    }

    try {
      final meuFirebaseUid = _auth.currentUser!.uid;

      await _firestore
          .collection('conversas')
          .doc(conversaId)
          .collection('mensagens')
          .add({
            'image_url': imageUrl,
            'remetente_id': meuFirebaseUid,
            'remetente_backend_id': _currentBackendUserId,
            'timestamp': FieldValue.serverTimestamp(),
            'lida': false,
            'tipo': 'imagem',
          });

      await _firestore.collection('conversas').doc(conversaId).update({
        'ultima_mensagem': '📷 Imagem',
        'ultima_atualizacao': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      print('❌ Erro ao enviar imagem: $e');
      return false;
    }
  }

  // ============================================================
  // NOTIFICAÇÕES E LEITURA
  // ============================================================

  /// Marcar todas as mensagens de uma conversa como lidas
  Future<void> markMessagesAsRead(String conversaId) async {
    if (!_isInitialized) return;

    try {
      final meuFirebaseUid = _auth.currentUser!.uid;

      final messages = await _firestore
          .collection('conversas')
          .doc(conversaId)
          .collection('mensagens')
          .where('remetente_id', isNotEqualTo: meuFirebaseUid)
          .where('lida', isEqualTo: false)
          .get();

      for (var doc in messages.docs) {
        await doc.reference.update({'lida': true});
      }
    } catch (e) {
      print('❌ Erro ao marcar mensagens como lidas: $e');
    }
  }

  /// Contar mensagens não lidas de uma conversa
  Future<int> getUnreadCount(String conversaId) async {
    if (!_isInitialized) return 0;

    try {
      final meuFirebaseUid = _auth.currentUser!.uid;

      final messages = await _firestore
          .collection('conversas')
          .doc(conversaId)
          .collection('mensagens')
          .where('remetente_id', isNotEqualTo: meuFirebaseUid)
          .where('lida', isEqualTo: false)
          .get();

      return messages.docs.length;
    } catch (e) {
      print('❌ Erro ao contar não lidas: $e');
      return 0;
    }
  }

  /// Contar total de mensagens não lidas em todas as conversas
  Future<int> getTotalUnreadCount() async {
    if (!_isInitialized) return 0;

    try {
      final conversas = await getConversations().first;
      int total = 0;

      for (var doc in conversas.docs) {
        total += await getUnreadCount(doc.id);
      }

      return total;
    } catch (e) {
      print('❌ Erro ao contar total não lidas: $e');
      return 0;
    }
  }

  // ============================================================
  // UTILITÁRIOS
  // ============================================================

  /// Obter nome do participante de uma conversa
  String getParticipantName(
    Map<String, dynamic> conversaData,
    String currentBackendId,
  ) {
    final participantesNomes =
        conversaData['participantes_nomes'] as Map<String, dynamic>;

    for (var entry in participantesNomes.entries) {
      if (entry.key != currentBackendId) {
        return entry.value;
      }
    }
    return 'Usuário';
  }

  /// Formatar timestamp para exibição (ex: "2h", "3d")
  String formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return '';

    final date = timestamp.toDate();
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    } else {
      return 'agora';
    }
  }

  /// Formatar hora para exibição (ex: "14:30")
  String formatTime(Timestamp? timestamp) {
    if (timestamp == null) return '';

    final date = timestamp.toDate();
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  /// Limpar dados do usuário (logout - mantém Firebase)
  Future<void> clearUserData() async {
    _currentBackendUserId = null;
    _isInitialized = false;
    print('🧹 ChatService: dados do usuário limpos');
  }

  /// Sair completamente (logout do Firebase também)
  Future<void> signOut() async {
    await clearUserData();
    await _auth.signOut();
    print('🚪 ChatService: logout completo');
  }

  // ============================================================
  // BUSCA DE USUÁRIOS E SOLICITAÇÕES
  // ============================================================

  /// Buscar usuários pelo nome (exceto o próprio)
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado. Chame init() primeiro.');
    }

    if (query.isEmpty) return [];

    try {
      final usuariosSnapshot = await _firestore.collection('usuarios').get();

      List<Map<String, dynamic>> resultados = [];

      for (var doc in usuariosSnapshot.docs) {
        final userData = doc.data();
        final backendUserId = userData['backend_user_id'];

        if (backendUserId == _currentBackendUserId) continue;

        final userDetails = await _getUserDetailsFromBackend(backendUserId);

        if (userDetails != null) {
          final nome = userDetails['full_name'] ?? '';
          if (nome.toLowerCase().contains(query.toLowerCase())) {
            resultados.add({
              'backend_user_id': backendUserId,
              'firebase_uid': doc.id,
              'nome': nome,
              'email': userDetails['email'] ?? '',
              'avatar': userDetails['avatar'] ?? '',
              'online': userDetails['online'] ?? false,
            });
          }
        }
      }

      return resultados;
    } catch (e) {
      print('❌ Erro ao buscar usuários: $e');
      return [];
    }
  }

  /// Buscar detalhes do usuário no backend
  Future<Map<String, dynamic>?> _getUserDetailsFromBackend(
    String backendUserId,
  ) async {
    try {
      final response = await _apiService.getUserById(backendUserId);
      return response;
    } catch (e) {
      print('❌ Erro ao buscar detalhes do usuário: $e');
      return null;
    }
  }

  /// Enviar solicitação de conversa
  Future<bool> sendChatRequest({
    required String toBackendUserId,
    required String toUserNome,
    required String mensagemInicial,
  }) async {
    if (!_isInitialized) {
      print('❌ ChatService não inicializado ao enviar solicitação');
      return false;
    }

    try {
      final meuFirebaseUid = _auth.currentUser!.uid;

      final toFirebaseUid = await _getFirebaseUidByBackendId(toBackendUserId);
      if (toFirebaseUid == null) return false;

      final userData = await _apiService.getUserData();
      final meuNome = userData?['person']?['full_name'] ?? 'Usuário';

      await _firestore.collection('solicitacoes_chat').add({
        'remetente_backend_id': _currentBackendUserId,
        'remetente_firebase_uid': meuFirebaseUid,
        'remetente_nome': meuNome,
        'destinatario_backend_id': toBackendUserId,
        'destinatario_firebase_uid': toFirebaseUid,
        'destinatario_nome': toUserNome,
        'mensagem_inicial': mensagemInicial,
        'status': 'pendente',
        'criado_em': FieldValue.serverTimestamp(),
        'atualizado_em': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      print('❌ Erro ao enviar solicitação: $e');
      return false;
    }
  }

  /// Obter solicitações de chat recebidas (pendentes)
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

  /// Obter solicitações de chat enviadas
  Stream<QuerySnapshot> getSentChatRequests() {
    if (!_isInitialized) {
      throw Exception('ChatService não inicializado.');
    }

    return _firestore
        .collection('solicitacoes_chat')
        .where('remetente_backend_id', isEqualTo: _currentBackendUserId)
        .orderBy('criado_em', descending: true)
        .snapshots();
  }

  // chat_service.dart - Adicione este método

  /// Aguardar até que o chat esteja inicializado
  Future<bool> waitForInitialization({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    if (_isInitialized) return true;

    print('⏳ Aguardando inicialização do ChatService...');

    final completer = Completer<bool>();
    Timer? timer;

    // Verificar periodicamente
    void checkInitialization() {
      if (_isInitialized && !completer.isCompleted) {
        timer?.cancel();
        completer.complete(true);
      }
    }

    // Configurar timeout
    timer = Timer(timeout, () {
      if (!completer.isCompleted) {
        completer.complete(false);
        print('❌ Timeout ao aguardar inicialização do ChatService');
      }
    });

    // Verificar a cada 100ms
    Timer.periodic(const Duration(milliseconds: 100), (Timer periodicTimer) {
      if (_isInitialized) {
        periodicTimer.cancel();
        if (!completer.isCompleted) {
          timer?.cancel();
          completer.complete(true);
        }
      }
    });

    return completer.future;
  }

  /// Aceitar solicitação de chat e criar conversa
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
            'atualizado_em': FieldValue.serverTimestamp(),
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
      print('❌ Erro ao aceitar solicitação: $e');
      return null;
    }
  }

  /// Recusar solicitação de chat
  Future<bool> declineChatRequest(String solicitacaoId) async {
    if (!_isInitialized) return false;

    try {
      await _firestore
          .collection('solicitacoes_chat')
          .doc(solicitacaoId)
          .update({
            'status': 'recusado',
            'recusado_em': FieldValue.serverTimestamp(),
            'atualizado_em': FieldValue.serverTimestamp(),
          });
      return true;
    } catch (e) {
      print('❌ Erro ao recusar solicitação: $e');
      return false;
    }
  }
}
