class RutValidator {
  static String? validate(
    String? value, {
    String requiredMessage = 'Completa este campo',
  }) {
    if (value == null || value.trim().isEmpty) {
      return requiredMessage;
    }

    final rut = value.trim().toUpperCase();
    if (!RegExp(r'^\d{1,8}[0-9K]$').hasMatch(rut)) {
      return 'Ingresa el RUT sin puntos ni guion (ej. 123456785)';
    }

    final cuerpo = rut.substring(0, rut.length - 1);
    if (cuerpo.startsWith('0')) {
      return 'Ingresa un RUT válido (ej. 123456785)';
    }

    var suma = 0;
    var multiplicador = 2;
    for (var i = cuerpo.length - 1; i >= 0; i--) {
      suma += int.parse(cuerpo[i]) * multiplicador;
      multiplicador = multiplicador == 7 ? 2 : multiplicador + 1;
    }

    final resto = 11 - (suma % 11);
    final digitoVerificador = switch (resto) {
      11 => '0',
      10 => 'K',
      _ => resto.toString(),
    };

    if (rut[rut.length - 1] != digitoVerificador) {
      return 'El dígito verificador del RUT no es válido';
    }

    return null;
  }
}
