/// 홈 도감 카드의 "다음 목표" — 지금 개수보다 큰 가장 가까운 10의 배수.
///
/// 전체 개수([total])를 넘기지 않는다. 이미 다 모았거나 도감이 비어 있으면
/// 목표가 없으므로 null이다.
int? nextDogamGoal(int collected, int total) {
  if (total <= 0 || collected >= total) return null;
  final goal = (collected ~/ 10 + 1) * 10;
  return goal < total ? goal : total;
}
