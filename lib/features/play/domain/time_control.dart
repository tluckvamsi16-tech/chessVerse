/// Chess clock configuration.
class TimeControl {
  const TimeControl(this.name, this.category, this.initial, this.increment);

  final String name;
  final String category; // Blitz, Rapid, Classical, Custom, Unlimited
  final Duration initial;
  final Duration increment;

  bool get unlimited => initial == Duration.zero;

  String get label => unlimited
      ? 'No clock'
      : '${initial.inMinutes}+${increment.inSeconds}';

  static const unlimitedControl = TimeControl('Unlimited', 'Casual', Duration.zero, Duration.zero);

  static const presets = <TimeControl>[
    TimeControl('Blitz 3+2', 'Blitz', Duration(minutes: 3), Duration(seconds: 2)),
    TimeControl('Blitz 5+0', 'Blitz', Duration(minutes: 5), Duration.zero),
    TimeControl('Blitz 5+3', 'Blitz', Duration(minutes: 5), Duration(seconds: 3)),
    TimeControl('Rapid 10+0', 'Rapid', Duration(minutes: 10), Duration.zero),
    TimeControl('Rapid 15+10', 'Rapid', Duration(minutes: 15), Duration(seconds: 10)),
    TimeControl('Rapid 25+10', 'Rapid', Duration(minutes: 25), Duration(seconds: 10)),
    TimeControl('Classical 30+0', 'Classical', Duration(minutes: 30), Duration.zero),
    TimeControl('Classical 60+30', 'Classical', Duration(minutes: 60), Duration(seconds: 30)),
    TimeControl('Classical 90+30', 'Classical', Duration(minutes: 90), Duration(seconds: 30)),
  ];
}
