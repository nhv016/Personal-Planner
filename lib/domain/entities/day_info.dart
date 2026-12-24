class DayInfo {
  final String? id;       
  final DateTime date;    
  final String dayName;  
  final String emotion;   

  DayInfo({
    this.id,
    required this.date,
    required this.dayName,
    this.emotion = '☻',
  });
}