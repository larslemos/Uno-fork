import 'package:flutter/material.dart';

class EducandoData {
  final String id;
  final String nome;
  final String status;
  final Color statusColor;
  final String ultimaAtualizacao;
  final String? dataNascimento;
  final String? genero;
  final String? escola;
  final String? classe;

  EducandoData({
    required this.id,
    required this.nome,
    required this.status,
    required this.statusColor,
    required this.ultimaAtualizacao,
    this.dataNascimento,
    this.genero,
    this.escola,
    this.classe,
  });
}
