import 'package:flutter/material.dart';

class AppStrings {
  final Locale locale;

  const AppStrings(this.locale);

  factory AppStrings.of(BuildContext context) {
    return AppStrings(Localizations.localeOf(context));
  }

  String text(String english) {
    if (locale.languageCode != 'ar') return english;
    return _arabic[english] ?? english;
  }

  static const Map<String, String> _arabic = {
    'Home': 'الرئيسية',
    'Category': 'التصنيفات',
    'Cart': 'السلة',
    'Profile': 'الملف الشخصي',
    'Search books': 'ابحث عن الكتب',
    'Search': 'بحث',
    'Toggle language': 'تغيير اللغة',
    'Toggle theme': 'تغيير المظهر',
    'Could not save your setting. Please try again.':
        'تعذر حفظ الإعداد. حاول مرة أخرى.',
    'Search books, authors, or categories': 'ابحث عن كتاب أو مؤلف أو تصنيف',
    'Search by book title, author, or category.':
        'ابحث باسم الكتاب أو المؤلف أو التصنيف.',
    'No matching books found.': 'لم يتم العثور على كتب مطابقة.',
    'Clear search': 'مسح البحث',
    'Notifications': 'الإشعارات',
    'My Cart': 'سلة التسوق',
    'Your cart is empty': 'سلتك فارغة',
    'Browse books and tap "Add to Cart" to start shopping.':
        'تصفح الكتب واضغط على "أضف إلى السلة" لبدء التسوق.',
    'Books on Sale': 'كتب عليها خصم',
    'Categories': 'التصنيفات',
    'Top of Week': 'الأعلى هذا الأسبوع',
    'Best Vendors': 'الأكثر مبيعًا',
    'Authors': 'المؤلفون',
    'See all': 'عرض الكل',
    'Settings': 'الإعدادات',
    'Language': 'اللغة',
    'Dark Mode': 'الوضع الداكن',
    'User': 'مستخدم',
    'My Account': 'حسابي',
    'Your Favorites': 'المفضلة',
    'Order History': 'سجل الطلبات',
    'Help Center': 'مركز المساعدة',
    'Logout': 'تسجيل الخروج',
    'Are you sure you want to log out of your account?':
        'هل أنت متأكد من تسجيل الخروج من حسابك؟',
    'Log Out': 'تسجيل الخروج',
    'Cancel': 'إلغاء',
    'Back to Admin Dashboard': 'العودة إلى لوحة الإدارة',
  };
}
