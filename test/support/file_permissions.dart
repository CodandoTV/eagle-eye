import 'dart:io';

/// Whether this process can still read [path] after its permission bits were
/// restricted.
///
/// Permission tests use it to skip when the environment ignores file modes:
/// root, Docker images that bypass DAC checks, and some mounts can read a
/// `chmod 000` path, so those tests would otherwise fail for an environmental
/// reason instead of a regression.
///
/// Directories are probed by listing them, files by reading them.
bool canRead(String path) {
  try {
    if (FileSystemEntity.isDirectorySync(path)) {
      Directory(path).listSync();
    } else {
      File(path).readAsStringSync();
    }
    return true;
  } on FileSystemException {
    return false;
  }
}
