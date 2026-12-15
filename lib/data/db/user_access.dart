import 'package:sqflite/sqflite.dart';

import '../../core/errors/app_exception.dart';
import '../models/user_model.dart';
import 'database_helper.dart';

Future<void> requireUserAccess(
  DatabaseExecutor db,
  int userId, {
  bool adminOnly = false,
}) async {
  final users = await db.query(
    DatabaseHelper.tableUsers,
    columns: ['role'],
    where: 'id = ? AND is_active = 1',
    whereArgs: [userId],
  );
  if (users.isEmpty ||
      (adminOnly && users.single['role'] != UserModel.roleAdmin)) {
    throw const PermissionException();
  }
}
