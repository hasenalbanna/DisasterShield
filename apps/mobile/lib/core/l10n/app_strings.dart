enum AppLanguage { en, si, ta }

extension AppLanguageX on AppLanguage {
  String get code => switch (this) {
        AppLanguage.en => 'en',
        AppLanguage.si => 'si',
        AppLanguage.ta => 'ta',
      };

  String get shortLabel => switch (this) {
        AppLanguage.en => 'EN',
        AppLanguage.si => 'සිං',
        AppLanguage.ta => 'தமி',
      };

  String get displayName => switch (this) {
        AppLanguage.en => 'English',
        AppLanguage.si => 'සිංහල',
        AppLanguage.ta => 'தமிழ்',
      };

  static AppLanguage fromCode(String? code) => switch (code) {
        'si' => AppLanguage.si,
        'ta' => AppLanguage.ta,
        _ => AppLanguage.en,
      };
}

class AppStrings {
  final AppLanguage lang;
  const AppStrings(this.lang);

  String get appName => 'DisasterShield';

  // Bottom Navigation
  String get navRadar => switch (lang) {
        AppLanguage.en => 'Radar',
        AppLanguage.si => 'රේඩාර්',
        AppLanguage.ta => 'ரேடார்',
      };
  String get navReport => switch (lang) {
        AppLanguage.en => 'Report',
        AppLanguage.si => 'වාර්තා',
        AppLanguage.ta => 'புகார்',
      };
  String get navSos => 'SOS';
  String get navTracker => switch (lang) {
        AppLanguage.en => 'Tracker',
        AppLanguage.si => 'ලුහුබැඳුම',
        AppLanguage.ta => 'கண்காணிப்பு',
      };
  String get navSafety => switch (lang) {
        AppLanguage.en => 'Safety',
        AppLanguage.si => 'ආරක්ෂාව',
        AppLanguage.ta => 'பாதுகாப்பு',
      };
  String get navQuest => switch (lang) {
        AppLanguage.en => 'Quest',
        AppLanguage.si => 'ක්‍රීඩාව',
        AppLanguage.ta => 'விளையாட்டு',
      };

  // Header & Hero
  String get heyFalcon => switch (lang) {
        AppLanguage.en => 'Hey Falcon',
        AppLanguage.si => 'හේ ෆැල්කන්',
        AppLanguage.ta => 'ஹே பால்கன்',
      };
  String get staySafe => switch (lang) {
        AppLanguage.en => 'Stay Safe',
        AppLanguage.si => 'ආරක්ෂිතව සිටින්න',
        AppLanguage.ta => 'பாதுகாப்பாக இருங்கள்',
      };
  String get commandCenter => switch (lang) {
        AppLanguage.en => 'DISASTER COMMAND CENTER',
        AppLanguage.si => 'ආපදා මෙහෙයුම් මධ්‍යස්ථානය',
        AppLanguage.ta => 'பேரிடர் கட்டுப்பாட்டு மையம்',
      };
  String get safeRoutes => switch (lang) {
        AppLanguage.en => 'Safe Routes',
        AppLanguage.si => 'ආරක්ෂිත මාර්ග',
        AppLanguage.ta => 'பாதுகாப்பான வழிகள்',
      };
  String get stormWatchTitle => switch (lang) {
        AppLanguage.en => 'Storm Watch Terminal',
        AppLanguage.si => 'කුණාටු අවදානම් පර්යන්තය',
        AppLanguage.ta => 'புயல் எச்சரிக்கை மையம்',
      };
  String get safetyQuestTitle => switch (lang) {
        AppLanguage.en => 'Safety Quest · Kids Game',
        AppLanguage.si => 'ආරක්ෂක ක්‍රීඩාව · ළමා',
        AppLanguage.ta => 'பாதுகாப்பு விளையாட்டு',
      };
}
