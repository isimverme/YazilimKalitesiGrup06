import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/errors/app_exception.dart';
import '../../../data/db/database_helper.dart';
import '../../../data/models/user_model.dart';

class AuthRepository {
  AuthRepository(this._database);

  final DatabaseHelper _database;

  static const _defaultUsers = [
    UserModel(
      username: 'admin',
      passwordHash:
          'YWRtaW4tc3Rvay1rdXJ1bHVtLXYx:VQs49yLg6lRaZfATLICXyE16tnVGc30LFZuebJofilk=',
      role: UserModel.roleAdmin,
    ),
    UserModel(
      username: 'staff',
      passwordHash:
          'c3RhZmYtc3Rvay1rdXJ1bHVtLXYx:bWB70zoF9PUqkHegT38+VcM9xQ+lXbSpRy5M85ikSPQ=',
      role: UserModel.roleStaff,
    ),
  ];

  Future<UserModel> signIn(String username, String password) async {
    final db = await _database.database;
    final user = await db.transaction((txn) async {
      for (final account in _defaultUsers) {
        await txn.insert(
          DatabaseHelper.tableUsers,
          account.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      final rows = await txn.query(
        DatabaseHelper.tableUsers,
        where: 'username = ? AND is_active = 1',
        whereArgs: [username.trim().toLowerCase()],
        limit: 1,
      );
      return rows.isEmpty ? null : UserModel.fromMap(rows.single);
    });
    final passwordHash = user?.passwordHash ?? _defaultUsers.first.passwordHash;
    final matches = await compute(_passwordMatches, (password, passwordHash));
    if (user == null || !matches) {
      throw const ValidationException('Kullanıcı adı veya şifre hatalı.');
    }
    return user;
  }
}

bool _passwordMatches((String, String) credential) {
  final (password, storedHash) = credential;
  final parts = storedHash.split(':');
  if (parts.length != 2) return false;

  final salt = base64Decode(parts.first);
  final expected = base64Decode(parts.last);
  if (expected.length != 32) return false;

  // PBKDF2-HMAC-SHA256. A 32-byte key uses the first derivation block.
  final hmac = Hmac(sha256, utf8.encode(password));
  var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
  final derived = List<int>.of(block);
  for (var round = 1; round < 210000; round++) {
    block = hmac.convert(block).bytes;
    for (var index = 0; index < derived.length; index++) {
      derived[index] ^= block[index];
    }
  }

  var difference = 0;
  for (var index = 0; index < derived.length; index++) {
    difference |= derived[index] ^ expected[index];
  }
  return difference == 0;
}
