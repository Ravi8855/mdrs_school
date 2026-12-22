import 'static_data.dart';

class Batch2015Friend {
  final String name;
  final String house;
  final String role;
  final List<String> groups;
  final String scrambleClue;

  const Batch2015Friend({
    required this.name,
    required this.house,
    required this.role,
    required this.groups,
    required this.scrambleClue,
  });
}

class SquadVerdict {
  final String title;
  final String subtitle;

  const SquadVerdict({required this.title, required this.subtitle});
}

class BellRushChallenge {
  final String tag;
  final String prompt;
  final bool Function(Batch2015Friend) matcher;

  const BellRushChallenge({
    required this.tag,
    required this.prompt,
    required this.matcher,
  });
}

class Batch2015Roster {
  static const Map<String, ({String house, String role, List<String> groups, String clue})>
      _metadataByName = {
    "Ambadas": (
      house: "Krishna House",
      role: "House Leader • BAMS Bidar",
      groups: ["leader", "topper", "krishna", "medical"],
      clue: "Krishna House Leader who pursued BAMS in Bidar",
    ),
    "Arun": (
      house: "Bhima House",
      role: "House Leader • BAMS Udupi",
      groups: ["leader", "backbencher", "bhima", "medical"],
      clue: "Bhima House Leader who pursued BAMS in Udupi",
    ),
    "Bhimu": (
      house: "Sindhu House",
      role: "Sindhu House • B.Sc MCZ & Paramedical",
      groups: ["backbencher", "sindhu"],
      clue: "Sindhu House legend • B.Sc MCZ & Paramedical in Gulbarga",
    ),
    "Bhimashankar": (
      house: "Sindhu House",
      role: "Sindhu House • PU Science",
      groups: ["sindhu", "wanted"],
      clue: "Sindhu House alum who studied PU Science in Bangalore",
    ),
    "Hrutik": (
      house: "Godhawari House",
      role: "House Leader • BHMS Dharwad",
      groups: ["leader", "topper", "godhawari", "medical"],
      clue: "Godhawari House Leader who studied BHMS in Dharwad",
    ),
    "Jattappa": (
      house: "Godhawari House",
      role: "Godhawari House • 2nd PUC",
      groups: ["godhawari", "backbencher"],
      clue: "Godhawari House batchmate known for cool campus vibes",
    ),
    "Ningappa": (
      house: "Krishna House",
      role: "Krishna House • 2015 Batch",
      groups: ["krishna"],
      clue: "Krishna House loyalist from the golden 2015 batch",
    ),
    "Mallikarjun": (
      house: "Godhawari House",
      role: "Godhawari • Mess Legend",
      groups: ["godhawari", "wanted"],
      clue: "Godhawari House roommate & mess table regular",
    ),
    "Marilinga": (
      house: "Krishna House",
      role: "Krishna • B.Com Bangalore",
      groups: ["krishna", "wanted"],
      clue: "Krishna House alum who studied B.Com in Bangalore",
    ),
    "Ravi": (
      house: "Sindhu House",
      role: "House Leader • Software Eng.",
      groups: ["leader", "sindhu"],
      clue: "Sindhu House Leader who became a Software Engineer",
    ),
    "Vinod": (
      house: "Sindhu House",
      role: "Sindhu House • B.A Vijayapur",
      groups: ["sindhu", "backbencher", "same"],
      clue: "Sindhu House backbench thinker who went to Vijayapur",
    ),
    "Viresh": (
      house: "Godhawari House",
      role: "Godhawari • MBBS Russia",
      groups: ["godhawari", "wanted", "comedian", "medical", "same"],
      clue: "Class comedian & doctor who pursued MBBS in Russia",
    ),
    "Chandrashekar": (
      house: "Bhima House",
      role: "Bhima House • B.A Yadgir",
      groups: ["bhima"],
      clue: "Bhima House roommate with the longest name on the roster",
    ),
    "Gollalappa": (
      house: "Krishna House",
      role: "Krishna • M.Com Kalaburagi",
      groups: ["krishna", "comedian"],
      clue: "Krishna House humor star who studied M.Com in Kalaburagi",
    ),
    "Sunil": (
      house: "Bhima House",
      role: "Bhima House • Paramedical",
      groups: ["bhima", "startsS"],
      clue: "Bhima House alum working in Paramedical field",
    ),
    "Ambika": (
      house: "Kaveri House",
      role: "Kaveri • Forensic Science",
      groups: ["topper", "kaveri"],
      clue: "Kaveri House topper in M.Sc Forensic Science in Bangalore",
    ),
    "Bheembai": (
      house: "Girls Wing",
      role: "B.A Gulbarga • 2015 Batch",
      groups: ["girls"],
      clue: "Girls Wing alumna who completed B.A in Gulbarga",
    ),
    "Chaitra": (
      house: "Kaveri House",
      role: "House Leader • B.Sc CBZ",
      groups: ["leader", "kaveri", "comedian", "backbencher", "girls"],
      clue: "Kaveri House Leader & cheerful Paramedical/CBZ scholar",
    ),
    "Ganga": (
      house: "Ganga House",
      role: "Ganga House • B.Sc Nursing",
      groups: ["topper", "ganga", "medical", "girls"],
      clue: "Shared her name with a Girls Hostel house • Nursing Raichur",
    ),
    "Mallamma": (
      house: "Girls Wing",
      role: "Girls Wing • Diploma Nursing",
      groups: ["comedian", "backbencher", "girls"],
      clue: "Girls Wing legend known for laughs & Diploma in Nursing",
    ),
    "Ningamma": (
      house: "Girls Wing",
      role: "Girls Wing • 2015 Batch",
      groups: ["girls"],
      clue: "2015 Girls Wing classmate always smiling in assembly",
    ),
    "Parvati": (
      house: "Kaveri House",
      role: "Kaveri House • B.A Surapur",
      groups: ["kaveri", "girls"],
      clue: "Kaveri House friend who completed B.A in Surapur",
    ),
    "Prema": (
      house: "Ganga House",
      role: "House Leader • B.Sc Surapur",
      groups: ["leader", "topper", "ganga", "girls"],
      clue: "Ganga House Leader who studied B.Sc in Surapur",
    ),
    "Roopa": (
      house: "Yamuna House",
      role: "Yamuna House • 2015 Batch",
      groups: ["yamuna", "backbencher", "girls"],
      clue: "Yamuna House roommate from the 2015 Girls Wing",
    ),
    "Savita": (
      house: "Yamuna House",
      role: "Yamuna • B.Sc (CBZ) Scholar",
      groups: ["topper", "yamuna", "startsS", "girls"],
      clue: "Yamuna House B.Sc (CBZ) topper starting with S",
    ),
    "Sharanamma": (
      house: "Ganga House",
      role: "Ganga House • 2015 Batch",
      groups: ["ganga", "wanted", "startsS", "girls"],
      clue: "Ganga House roommate whose name starts with Sh",
    ),
    "Shweta": (
      house: "Kaveri House",
      role: "Kaveri • B.Sc Nursing Gulbarga",
      groups: ["topper", "kaveri", "startsS", "girls"],
      clue: "Kaveri House scholar who pursued B.Sc Nursing in Gulbarga",
    ),
    "Shweta H": (
      house: "Girls Wing",
      role: "Girls Wing • 2015 Batch",
      groups: ["startsS", "girls"],
      clue: "Has an initial H at the end to tell two namesakes apart",
    ),
    "Suvarna": (
      house: "Girls Wing",
      role: "Girls Wing • B.Sc Nursing",
      groups: ["backbencher", "same", "startsS", "girls"],
      clue: "B.Sc Nursing alumna whose name starts with Su",
    ),
    "Umashree": (
      house: "Kaveri House",
      role: "Kaveri • B.Sc Surapur",
      groups: ["kaveri", "backbencher", "girls"],
      clue: "Kaveri House friend who completed B.Sc in Surapur",
    ),
    "Mahesh": (
      house: "Godhawari House",
      role: "Godhawari • B.A Shahapur",
      groups: ["godhawari", "same"],
      clue: "Godhawari House alum who studied B.A right in Shahapur",
    ),
    "Praveen": (
      house: "Bhima House",
      role: "Bhima House • PUC Shahapur",
      groups: ["bhima"],
      clue: "Bhima House friend who completed PUC in Shahapur",
    ),
    "Suchitra": (
      house: "Yamuna House",
      role: "House Leader • Nursing",
      groups: ["leader", "topper", "yamuna", "startsS", "girls"],
      clue: "Yamuna House Leader & Nursing star starting with S",
    ),
    "Shreedevi": (
      house: "Ganga House",
      role: "Ganga House • 2015 Batch",
      groups: ["ganga", "startsS", "girls"],
      clue: "Ganga House alumna starting with Sh",
    ),
    "Mamtha": (
      house: "Yamuna House",
      role: "Yamuna House • 2015 Batch",
      groups: ["yamuna", "girls"],
      clue: "Yamuna House batchmate starting with M",
    ),
    "Archana": (
      house: "Girls Wing",
      role: "Girls Wing • 2015 Batch",
      groups: ["girls"],
      clue: "Girls Wing 2015 alumna starting with A",
    ),
  };

  /// All 36 friends strictly sourced from [StaticData.batch2015].
  static final List<Batch2015Friend> friends = StaticData.batch2015.map((name) {
    final meta = _metadataByName[name];
    return Batch2015Friend(
      name: name,
      house: meta?.house ?? "MDRS 2015",
      role: meta?.role ?? "2015 Batch Legend",
      groups: meta?.groups ?? const [],
      scrambleClue: meta?.clue ?? "Proud member of the 2015 batch",
    );
  }).toList(growable: false);

  static const List<String> whoGotCaughtQuestions = [
    "🚨 Who pretended to sleep through the 6 AM bell, then ran fastest at 8 AM for chai & khari?",
    "💸 If the 2015 batch goes on a trip tomorrow, who mysteriously vanishes when the bill arrives?",
    "🍲 Who always stood first in line when hot jalebi or special lunch was served in the mess?",
    "😴 Who could fall asleep sitting upright during afternoon class and still say 'Present Sir!'?",
    "😂 Who STILL laughs hardest when someone says 'Yakavoolee tammya!'?",
    "🏃 Who packed their bag 3 minutes early waiting to sprint at the 5:00 PM bell?",
    "🏏 Who kept shouting 'Last ball! One more over!' even after sunset on the ground?",
    "📱 Who views every 2015 WhatsApp status silently within 5 minutes without replying?",
    "🍛 Who owes the entire 2015 batch a grand biryani treat this year?",
    "🙏 Who prayed hardest for a hostel power cut during 9 PM night study hour?",
    "🤫 Who knew all the campus news across every single house before anyone else?",
    "🎭 Who acted completely innocent in front of Raju Anna or Madhu Anna right after making noise?",
    "📖 Who borrowed everyone's neat notes one day before the board exam and still topped?",
    "🥁 Who started bench-drumming the moment any teacher walked out of the classroom?",
  ];

  static const List<SquadVerdict> squadVerdicts = [
    SquadVerdict(
      title: "🏆 Unstoppable Hostel Trio!",
      subtitle: "98% Exam Survival • 100% chance of finishing mess jalebis before anyone notices!",
    ),
    SquadVerdict(
      title: "🔥 Backbench Champions!",
      subtitle: "95% Comedy Score • Guaranteed to start laughing during two continuous afternoon classes!",
    ),
    SquadVerdict(
      title: "🏏 Ground Legends Squad!",
      subtitle: "99% Last-Over Clutch • Plays till dark on the Dorigudda ground every evening!",
    ),
    SquadVerdict(
      title: "🌙 Midnight Chai Syndicate!",
      subtitle: "96% Dorm Loyalty • Always covers for friends when hostel attendance is checked!",
    ),
    SquadVerdict(
      title: "👑 Golden 2015 Dream Team!",
      subtitle: "100% Unbreakable Bond • Ready for an instant MDRS reunion today!",
    ),
  ];

  static final List<BellRushChallenge> bellRushChallenges = [
    BellRushChallenge(
      tag: "HOUSE LEADERS",
      prompt: "Quick! Tap a 2015 Hostel House Leader!",
      matcher: (p) => p.groups.contains("leader"),
    ),
    BellRushChallenge(
      tag: "TOP SCHOLARS",
      prompt: "Homework check! Tap a 2015 Topper / Scholar!",
      matcher: (p) => p.groups.contains("topper"),
    ),
    BellRushChallenge(
      tag: "CLASS COMEDIANS",
      prompt: "Need laughs! Tap a Class Comedian legend!",
      matcher: (p) => p.groups.contains("comedian"),
    ),
    BellRushChallenge(
      tag: "KRISHNA HOUSE",
      prompt: "Roll call! Tap someone from Krishna House!",
      matcher: (p) => p.groups.contains("krishna"),
    ),
    BellRushChallenge(
      tag: "SINDHU HOUSE",
      prompt: "Ground line-up! Tap a Sindhu House classmate!",
      matcher: (p) => p.groups.contains("sindhu"),
    ),
    BellRushChallenge(
      tag: "GODHAWARI HOUSE",
      prompt: "Find a Godhawari House legend fast!",
      matcher: (p) => p.groups.contains("godhawari"),
    ),
    BellRushChallenge(
      tag: "KAVERI HOUSE",
      prompt: "Roll call! Tap a classmate from Kaveri House!",
      matcher: (p) => p.groups.contains("kaveri"),
    ),
    BellRushChallenge(
      tag: "YAMUNA & GANGA",
      prompt: "Find someone from Yamuna or Ganga House!",
      matcher: (p) => p.groups.contains("yamuna") || p.groups.contains("ganga"),
    ),
    BellRushChallenge(
      tag: "BHIMA HOUSE",
      prompt: "Roll call! Tap a Bhima House legend!",
      matcher: (p) => p.groups.contains("bhima"),
    ),
    BellRushChallenge(
      tag: "STARTS WITH 'S'",
      prompt: "Speed Round! Tap any 2015 friend starting with 'S'!",
      matcher: (p) => p.name.startsWith("S"),
    ),
    BellRushChallenge(
      tag: "STARTS WITH 'A'",
      prompt: "Speed Round! Tap any 2015 friend starting with 'A'!",
      matcher: (p) => p.name.startsWith("A"),
    ),
    BellRushChallenge(
      tag: "MEDICAL & NURSING",
      prompt: "Call the doctors & nurses! Tap a Medical / Nursing alum!",
      matcher: (p) => p.groups.contains("medical") || p.role.contains("Nursing"),
    ),
  ];
}
