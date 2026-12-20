/// Confere se uma coordenada é plausível para o sistema (dentro do Brasil).
///
/// Coordenadas digitadas sem ponto ou sem o sinal de menos (ex.: 945571 em
/// vez de -9.45571) caem fora dessa faixa e são tratadas como "sem
/// localização", para não jogar o mapa para o outro lado do mundo.
bool coordenadaValida(double? lat, double? lng) {
  if (lat == null || lng == null) return false;
  return lat >= -34 && lat <= 6 && lng >= -74 && lng <= -28;
}

/// Mensagem de erro para latitude/longitude digitadas, ou null se ok.
String? erroCoordenada(double? valor, {required bool latitude}) {
  if (valor == null) return 'Número inválido';
  if (valor > 0)
    return 'Falta o sinal de menos (ex.: ${latitude ? '-9.75' : '-36.66'})';
  final ok = latitude
      ? (valor >= -34 && valor <= 6)
      : (valor >= -74 && valor <= -28);
  if (!ok) {
    return latitude
        ? 'Latitude fora do Brasil (ex.: -9.75)'
        : 'Longitude fora do Brasil (ex.: -36.66)';
  }
  return null;
}
