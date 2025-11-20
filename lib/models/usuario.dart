class Usuario {
  final int id;
  final String codUsuario;
  final String nombreCompleto;
  final String email;
  final int rolId;

  Usuario({
    required this.id,
    required this.codUsuario,
    required this.nombreCompleto,
    required this.email,
    required this.rolId,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id'],
      codUsuario: json['cod_usuario'],
      nombreCompleto: json['nombre_completo'],
      email: json['email'],
      rolId: json['rol_id'],
    );
  }
}
