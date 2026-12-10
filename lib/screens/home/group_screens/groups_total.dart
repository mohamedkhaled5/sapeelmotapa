/// الرقم اللي بيتعرض في هيدر "إجمالي المجموعات" بعد ما القائمة بقت
/// بتتحمّل على دفعات.
///
/// لو الصفحة المحمّلة أقل من حجم الصفحة يبقى كل المجموعات موجودة،
/// والعدد الحقيقي هو عدد المحمّل. لو الصفحة مليانة يبقى فيه مجموعات
/// مش محمّلة، وساعتها بنحتاج عدّاد Firestore؛ ولو العدّاد فشل بنرجع
/// لعدد المحمّل بدل ما نعرض رقم غلط.
int groupsTotalForHeader({
  required int loaded,
  required int pageSize,
  int? aggregateCount,
}) {
  if (loaded < pageSize) return loaded;
  return aggregateCount ?? loaded;
}
