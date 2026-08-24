import 'dart:io';
import 'package:external_path/external_path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';


class LogFileManager {
  // Get the file path for the log file
  static Future<String> _getLogFilePath() async {
    final directory = await getExternalStorageDirectory();
    final logDir = Directory('${directory?.path}/Logs');
    print("path : "+directory!.path.toString());

    // Create the directory if it doesn't exist
    if (!await logDir.exists()) {
      await logDir.create(recursive: true);
      print(" not Exists");

    }else
      {
        print("Exists");
      }

    // Log file name with current date
    final logFileName = 'log_${DateFormat('yyyyMMdd').format(DateTime.now())}.txt';
    return '${logDir.path}/$logFileName';
  }

  // Write a log message to the log file
/*  static Future<void> writeLog(String message) async {
    try {
      final filePath = await _getLogFilePath();
      final logFile = File(filePath);

      final logMessage = '${DateTime.now().toIso8601String()} - $message\n';
      await logFile.writeAsString(logMessage, mode: FileMode.append);
      //print("Log written: $logMessage");
    } catch (e) {
      print("Failed to write log: $e");
    }
  }*/

  static Future<void> writeLog(String sBody) async {
    try {
      final directory = await getExternalStorageDirectory();

      if (directory == null) return;

      final logDir = Directory('${directory.path}/PetTrackerLogs');

      if (!await logDir.exists()) {
        await logDir.create(recursive: true);
      }

      final logFile = File('${logDir.path}/Log.txt');

      final time = DateTime.now().toIso8601String();

      await logFile.writeAsString(
        '$time , $sBody\n',
        mode: FileMode.append,
      );

      print("Log saved: ${logFile.path}");
    } catch (e) {
      print("Log write error: $e");
    }
  }
}

class FileWriter {
  final File file;
  final bool append;

  FileWriter(this.file, this.append);

  Future<void> appendData(String data) async {
    await file.writeAsString(data, mode: append ? FileMode.append : FileMode.write);
  }

  Future<void> close() async {
    // No explicit close needed for Dart's File operations
  }
}


/// hand written log generate code
/*
class LogManagerTrackingData {
  static Future<void> writeLog(String logBody) async {
    String time = DateTime.now().toIso8601String();

    String path = await ExternalPath.getExternalStoragePublicDirectory(ExternalPath.DIRECTORY_DOCUMENTS);
    Directory root = Directory("$path/Flutter Attendance APP LogFile");
    if(!await root.exists()){
      root.create(recursive: true);
    }
    File file = File("$root/TrackingLogs.txt");

    file.writeAsString('$time , $logBody\n', mode: FileMode.append);
  }
}*/
