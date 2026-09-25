import 'dart:convert';
import 'dart:io';

import 'package:air_desk/api/api_config.dart';
import 'package:air_desk/core/failures/failure.dart';
import 'package:dartz/dartz.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ShareRepository {
  Future<Map<String, dynamic>> getEditFiles(String editCode) async {
    const baseUrl = ApiConfig.baseUrl; 
    final url = '$baseUrl/desk/edit/$editCode';
    final response = await http.get(Uri.parse(url));
    final responseBody = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return responseBody['data'];
    } else {
      throw Exception('Desk has expired and cannot be edited');
    }
  }

  Future<Either<Failure, Unit>> updateEdit({
    required String editAdminCode,
    required String content,
    required List<String> imagesToRemove,
    required List<File> newFiles,
  }) async {

    const baseUrl = ApiConfig.baseUrl; 
    final uri = Uri.parse('$baseUrl/desk/edit/$editAdminCode');
    var request = http.MultipartRequest('PUT', uri);
    request.fields['content'] = content;
    request.fields['imagesToRemove'] = json.encode(imagesToRemove);

    for (var file in newFiles) {
      request.files.add(await http.MultipartFile.fromPath('files', file.path));
    }

    try {
      var response = await request.send();
      if (response.statusCode == 200) {
        return const Right(unit);
      } else {
        return Left(ServerFailure(response.reasonPhrase ?? 'Update Edit failed'));
      }
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Future<Either<Failure, Unit>> submitToDesk({
    required String deskName,
    required String content,
    required List<File> files,
  }) async {
    const baseUrl = ApiConfig.baseUrl; 
    final url = Uri.parse('$baseUrl/mydesk/submit/${deskName.replaceAll('@', '')}');
    var request = http.MultipartRequest('POST', url);
    request.fields['content'] = content;

    for (var file in files) {
      request.files.add(await http.MultipartFile.fromPath('files', file.path));
    }

    try {
      var response = await request.send();
      if (response.statusCode == 200 || response.statusCode == 201) {
        return const Right(unit);
      } else {
        return Left(ServerFailure(response.reasonPhrase ?? 'Invalid desk name, try again with another desk name'));
      }
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Future<List<File>> pickFiles() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.any,
      );

    if (result != null) {
      return result.files
          .where((f) => f.path != null && f.size <= ApiConfig.maxFileSizeBytes)
          .map((f) => File(f.path!))
          .toList();
    }
    return [];
  }

  Future<Either<Failure, Map<String, dynamic>>> postData({
    required String content,
    required bool isLive,
    required List<File> localFiles,
    required List<String> sharedFilePaths,
  }) async {

    const baseUrl = ApiConfig.baseUrl; 
    final url = Uri.parse("$baseUrl/desk/dynamic");
    var request = http.MultipartRequest('POST', url);
    request.fields['content'] = content;

    if (isLive) {
      request.fields['deskType'] = 'live';
    }

    for (var file in localFiles) {
      request.files.add(await http.MultipartFile.fromPath('files', file.path));
    }

    for (var path in sharedFilePaths) {
      request.files.add(await http.MultipartFile.fromPath('files', path));
    }

    var response = await request.send();
    var responseBody = await response.stream.bytesToString();
    debugPrint('Share Response Body: $responseBody');
    if (response.statusCode == 200) {
      return Right(jsonDecode(responseBody));
    } else {
      return Left(ServerFailure(response.reasonPhrase ?? ''));
    }
  }
}
