import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hamrokotha/features/auth/data/user_repository.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';

/// English/Nepali string tables. Missing keys fall back to English, and a
/// missing English entry falls back to the key itself — the app never
/// renders a blank because of localization.
class L {
  L._();

  static const supported = ['en', 'ne'];

  static String t(String locale, String key) =>
      _values[locale]?[key] ?? _values['en']![key] ?? key;

  static const _values = <String, Map<String, String>>{
    'en': {
      // Bottom nav
      'nav_home': 'Home',
      'nav_saved': 'Saved',
      'nav_listings': 'Listings',
      'nav_messages': 'Messages',
      'nav_inbox': 'Inbox',
      'nav_profile': 'Profile',
      // Common (only keys actually looked up via tr()/L.t)
      'common_filters': 'Filters',
      'common_apply': 'Apply',
      'common_reset': 'Reset',
      'common_cancel': 'Cancel',
      'common_close': 'Close',
      'common_all': 'All',
      // Profile
      'profile_member': 'Member',
      'profile_saved_rooms': 'Saved rooms',
      'profile_my_listings': 'My listings',
      'profile_quick_links': 'Quick links',
      'profile_account': 'Account',
      'profile_my_inquiries': 'My inquiries',
      'profile_my_reports': 'My reports',
      'profile_saved_searches': 'Saved searches',
      'profile_find_agent': 'Find an agent',
      'profile_logout': 'Logout',
      'profile_updated': 'Profile updated',
      // Settings
      'settings_title': 'Settings',
      'settings_account': 'Account & Security',
      'settings_account_info': 'Account information',
      'settings_sign_out': 'Sign out',
      'settings_sign_out_confirm': 'Are you sure you want to sign out?',
      'settings_notifications': 'Notifications',
      'settings_push': 'Push notifications',
      'settings_preferences': 'App preferences',
      'settings_language': 'Language',
      'settings_room_view': 'Room view',
      'settings_list': 'List',
      'settings_grid': 'Grid',
      'settings_support': 'Privacy & Support',
      'settings_about': 'About Hamro Kotha',
      'settings_about_body':
          'Hamro Kotha helps you find and list rental rooms across Nepal.',
      'settings_version': 'App version',
      // Home / search (only keys actually looked up via tr()/L.t)
      'home_search_hint': 'Search by location, property type...',
      'home_post_room': 'Have a room to rent?',
      'home_post_room_sub': 'Post it for free and reach seekers.',
      'home_post': 'Post FREE',
      'home_free': 'FREE',
      'home_explore': 'All rooms',
      'home_view_all': 'View All',
      'search_results': 'places found',
      'search_result': 'place found',
      'search_no_results': 'No results found',
      'search_no_results_sub': 'Try different keywords or remove some filters',
      'search_clear_filters': 'Clear filters',
      'search_property_type': 'Property Type',
      'search_price_range': 'Price Range',
      'search_features': 'Features',
      'search_furnishing': 'Furnishing',
      'search_furnished': 'Furnished',
      'search_semi': 'Semi-furnished',
      'search_unfurnished': 'Unfurnished',
      'search_verified_only': 'Verified listings only',
      'search_sort_newest': 'Newest',
      'search_sort_price_asc': 'Price: low to high',
      'search_sort_price_desc': 'Price: high to low',
      'search_sort_viewed': 'Most viewed',
      'search_sort_nearest': 'Nearest',
      'search_nearby': 'Nearby',
      'search_use_location': 'Use my location',
      'search_save': 'Save search',
      // Agents
      'agents_title': 'Verified Agents',
      'agents_subtitle': 'Browse admin-verified agents and their rentals.',
      'agents_search_hint': 'Search agents by name or area...',
      'agents_rentals': 'Active rentals',
      'agents_no_results': 'No agents found',
      // Reports
      'reports_title': 'My reports',
      'reports_empty': 'No reports yet',
      'reports_empty_sub': 'Listings you report will show up here.',
      // Analytics
      'analytics_title': 'Analytics',
      'analytics_visits': 'Visits',
      'analytics_visitors': 'Visitors',
      'analytics_inquiries': 'Inquiries',
      'analytics_accepted': 'Accepted',
      'analytics_trend': 'Last 14 days',
      'analytics_performance': 'Listing performance',
    },
    'ne': {
      'nav_home': 'होम',
      'nav_saved': 'सेभ',
      'nav_listings': 'लिस्टिङ',
      'nav_messages': 'सन्देश',
      'nav_inbox': 'इनबक्स',
      'nav_profile': 'प्रोफाइल',
      'common_filters': 'फिल्टरहरू',
      'common_apply': 'लागू गर्नुहोस्',
      'common_reset': 'रिसेट',
      'common_cancel': 'रद्द गर्नुहोस्',
      'common_close': 'बन्द गर्नुहोस्',
      'common_all': 'सबै',
      'profile_member': 'सदस्य',
      'profile_saved_rooms': 'सेभ गरिएका कोठा',
      'profile_my_listings': 'मेरा लिस्टिङ',
      'profile_quick_links': 'द्रुत लिङ्कहरू',
      'profile_account': 'खाता',
      'profile_my_inquiries': 'मेरा सोधपुछहरू',
      'profile_my_reports': 'मेरा रिपोर्टहरू',
      'profile_saved_searches': 'सेभ गरिएका खोजहरू',
      'profile_find_agent': 'एजेन्ट खोज्नुहोस्',
      'profile_logout': 'लगआउट',
      'profile_updated': 'प्रोफाइल अद्यावधिक भयो',
      // Settings
      'settings_title': 'सेटिङहरू',
      'settings_account': 'खाता र सुरक्षा',
      'settings_account_info': 'खाता जानकारी',
      'settings_sign_out': 'साइन आउट',
      'settings_sign_out_confirm': 'के तपाईं साँच्चै साइन आउट गर्न चाहनुहुन्छ?',
      'settings_notifications': 'सूचनाहरू',
      'settings_push': 'पुश सूचनाहरू',
      'settings_preferences': 'एप प्राथमिकताहरू',
      'settings_language': 'भाषा',
      'settings_room_view': 'कोठा दृश्य',
      'settings_list': 'सूची',
      'settings_grid': 'ग्रिड',
      'settings_support': 'गोपनीयता र सहयोग',
      'settings_about': 'मेरो कोठा बारे',
      'settings_about_body':
          'मेरो कोठाले नेपालभर भाडाका कोठा खोज्न र सूचीबद्ध गर्न सहयोग गर्छ।',
      'settings_version': 'एप संस्करण',
      'home_search_hint': 'स्थान, सम्पत्ति प्रकारले खोज्नुहोस्...',
      'home_post_room': 'भाडामा दिने कोठा छ?',
      'home_post_room_sub': 'नि:शुल्क पोस्ट गर्नुहोस् र खोज्नेसम्म पुग्नुहोस्।',
      'home_post': 'नि:शुल्क पोस्ट',
      'home_free': 'नि:शुल्क',
      'home_explore': 'सबै कोठाहरू',
      'home_view_all': 'सबै हेर्नुहोस्',
      'search_results': 'ठाउँ भेटिए',
      'search_result': 'ठाउँ भेटियो',
      'search_no_results': 'कुनै नतिजा भेटिएन',
      'search_no_results_sub': 'फरक शब्द प्रयोग गर्नुहोस् वा फिल्टर हटाउनुहोस्',
      'search_clear_filters': 'फिल्टर हटाउनुहोस्',
      'search_property_type': 'सम्पत्ति प्रकार',
      'search_price_range': 'मूल्य सीमा',
      'search_features': 'सुविधाहरू',
      'search_furnishing': 'फर्निसिङ',
      'search_furnished': 'फर्निस्ड',
      'search_semi': 'सेमी-फर्निस्ड',
      'search_unfurnished': 'अनफर्निस्ड',
      'search_verified_only': 'प्रमाणित लिस्टिङ मात्र',
      'search_sort_newest': 'नयाँ पहिले',
      'search_sort_price_asc': 'मूल्य: कमदेखि धेरै',
      'search_sort_price_desc': 'मूल्य: धेरैदेखि कम',
      'search_sort_viewed': 'धेरै हेरिएका',
      'search_sort_nearest': 'नजिकका',
      'search_nearby': 'नजिकै',
      'search_use_location': 'मेरो स्थान प्रयोग गर्नुहोस्',
      'search_save': 'खोज सेभ गर्नुहोस्',
      'agents_title': 'प्रमाणित एजेन्टहरू',
      'agents_subtitle': 'प्रमाणित एजेन्ट र तिनका भाडा हेर्नुहोस्।',
      'agents_search_hint': 'नाम वा क्षेत्रले एजेन्ट खोज्नुहोस्...',
      'agents_rentals': 'सक्रिय भाडाहरू',
      'agents_no_results': 'कुनै एजेन्ट भेटिएनन्',
      'reports_title': 'मेरा रिपोर्टहरू',
      'reports_empty': 'अहिलेसम्म कुनै रिपोर्ट छैन',
      'reports_empty_sub': 'तपाईंले रिपोर्ट गरेका लिस्टिङ यहाँ देखिनेछन्।',
      'analytics_title': 'एनालिटिक्स',
      'analytics_visits': 'अवलोकन',
      'analytics_visitors': 'अवलोकनकर्ता',
      'analytics_inquiries': 'सोधपुछहरू',
      'analytics_accepted': 'स्वीकृत',
      'analytics_trend': 'पछिल्ला १४ दिन',
      'analytics_performance': 'लिस्टिङ प्रदर्शन',
    },
  };
}

/// App language state ('en' | 'ne'). Persists to `users/{uid}.locale` so the
/// choice follows the account; defaults to the device locale.
class LocaleNotifier extends Notifier<String> {
  LocaleNotifier();

  @override
  String build() => ui.PlatformDispatcher.instance.locale.languageCode == 'ne'
      ? 'ne'
      : 'en';

  /// Apply the locale stored on the user document (called on sign-in).
  void applyRemote(String? code) {
    if (code == null || (code != 'en' && code != 'ne')) return;
    if (state != code) state = code;
  }

  /// Switch language now and persist to the user document (best-effort).
  Future<void> setLocale(String code) async {
    if (code != 'en' && code != 'ne') return;
    state = code;
    try {
      final user = ref.read(authStateProvider).asData?.value;
      if (user != null) {
        await ref.read(userRepositoryProvider).updateUser(user.uid, {
          'locale': code,
        });
      }
    } catch (_) {
      // Local switch already applied; persistence is best-effort.
    }
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, String>(
  LocaleNotifier.new,
);

/// Translate [key] with the current app language.
String tr(WidgetRef ref, String key) => L.t(ref.watch(localeProvider), key);
