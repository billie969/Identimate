enum AttendanceStatus {
  hadir('Hadir'),
  izin('Izin'),
  sakit('Sakit');

  const AttendanceStatus(this.label);

  final String label;

  static AttendanceStatus? fromLabel(String raw) {
    for (final value in AttendanceStatus.values) {
      if (value.label.toLowerCase() == raw.trim().toLowerCase()) {
        return value;
      }
    }
    return null;
  }
}
