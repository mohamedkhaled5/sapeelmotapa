import 'package:cloud_firestore/cloud_firestore.dart';

class StudentModel {
  String? id;

  /// قائمة معرّفات المجموعات التي ينتمي إليها الطالب.
  /// طالب واحد ممكن يكون في أكتر من مجموعة (مواد مختلفة أو نفس المادة).
  List<String> groupIds;

  /// اسم كل مجموعة (معرّف المجموعة → اسمها). مش بيتخزن على مستند
  /// الطالب: بيتكتب في نسخة المتابع بس (followerView)، عشان المتابع
  /// يعرض اسم المجموعة من غير صلاحية على مستندات المجموعات.
  Map<String, String> groupNames;

  String? name;
  String? parentName;
  String? parentRelation;
  String? phone;
  String? studentCode;
  String? teacherName;
  bool? conectWithPhone;
  bool? conectWithWhatsApp;

  StudentModel({
    this.id,
    this.groupIds = const [],
    this.groupNames = const {},
    this.name,
    this.parentName,
    this.parentRelation,
    this.phone,
    this.studentCode,
    this.teacherName,
    this.conectWithPhone,
    this.conectWithWhatsApp,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'groupIds': groupIds,
      'parentName': parentName,
      'parentRelation': parentRelation,
      'phone': phone,
      'studentCode': studentCode,
      if (teacherName != null) 'teacherName': teacherName,
      'conectWithPhone': conectWithPhone,
      'conectWithWhatsApp': conectWithWhatsApp,
    };
  }

  factory StudentModel.fromFirestore(DocumentSnapshot doc) {
    final json = doc.data() as Map<String, dynamic>;

    return StudentModel(
      id: doc.id,
      groupIds: List<String>.from(json["groupIds"] ?? const []),
      name: json["name"],
      parentName: json["parentName"],
      parentRelation: json["parentRelation"],
      phone: json["phone"],
      studentCode: json["studentCode"],
      teacherName: json["teacherName"],
      conectWithPhone: json["conectWithPhone"],
      conectWithWhatsApp: json["conectWithWhatsApp"],
    );
  }

  /// نسخة المتابع: الحقول اللي شاشة متابعة الطالب بتعرضها بس.
  /// مفيش هنا كود طالب ولا بيانات ولي أمر ولا تليفون.
  Map<String, dynamic> followerView() {
    return {
      'name': name ?? '',
      'groupIds': groupIds,
      'groupNames': groupNames,
      if (teacherName != null) 'teacherName': teacherName,
    };
  }

  StudentModel copyWith({
    List<String>? groupIds,
    Map<String, String>? groupNames,
  }) {
    return StudentModel(
      id: id,
      groupIds: groupIds ?? this.groupIds,
      groupNames: groupNames ?? this.groupNames,
      name: name,
      parentName: parentName,
      parentRelation: parentRelation,
      phone: phone,
      studentCode: studentCode,
      teacherName: teacherName,
      conectWithPhone: conectWithPhone,
      conectWithWhatsApp: conectWithWhatsApp,
    );
  }
}
