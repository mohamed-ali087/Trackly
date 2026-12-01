import 'package:flutter/material.dart';

// StatefulWidget: بنستخدمه لأن الشاشة فيها حالات بتتغير أثناء الاستخدام
// زي إظهار/إخفاء الباسورد وحالة الـ Loading.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

// الـ State هو الجزء المسؤول عن البيانات والحالات المتغيرة للشاشة.
class _LoginScreenState extends State<LoginScreen> {
  // GlobalKey: بنستخدمه للوصول للـ Form والتحكم فيه
  // بحيث نقدر نشغل الـ Validation لكل خاناته.
  final _formKey = GlobalKey<FormState>();

  // Controllers: بتحتفظ بالنص اللي المستخدم بيكتبه
  // ونقدر نجيب النص بعدين عن طريق .text
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  // true = الباسورد مخفي
  // false = الباسورد ظاهر
  bool _obscurePassword = true;

  // بنستخدمه لمعرفة هل عملية تسجيل الدخول شغالة ولا لأ
  // true = Loading
  // false = مفيش Loading
  bool _isLoading = false;

  // ألوان التصميم (مش جزء من منطق الـ Login)
  static const Color _bgColor = Color(0xFFFCF7F9);
  static const Color _primaryPlum = Color(0xFF6B1D4C);
  static const Color _darkText = Color(0xFF331126);
  static const Color _mutedText = Color(0xFF7D6372);
  static const Color _inputFill = Color(0xFFF9EDF2);

  // Dispose: لما الشاشة تتقفل، بننضف الـ Controllers
  // عشان نحرر الموارد اللي كانوا بيستخدموها.
  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // دي الدالة اللي بتتعامل مع عملية الـ Login
  // Mock Login = تسجيل دخول تجريبي، مش مربوط بباك إند حقيقي.
  Future<void> _handleMockLogin() async {
    // بنشغل الـ Validation بتاع الـ Form
    // لو فيه أي خانة مش مستوفية شروطها، validate() هترجع false
    // والـ return هيوقف الدالة هنا.
    if (!_formKey.currentState!.validate()) return;

    // بنغير حالة الـ Loading لـ true
    // setState بتبلغ Flutter إن الحالة اتغيرت
    // وبالتالي يعيد بناء الـ UI بالقيمة الجديدة.
    setState(() => _isLoading = true);

    // بنستنى نصف ثانية كأن فيه عملية تسجيل دخول بتحصل
    // await بتوقف تنفيذ باقي الدالة مؤقتًا لحد العملية دي ما تخلص
    // async بتسمح للدالة إنها تتعامل مع عمليات غير متزامنة.
    await Future.delayed(const Duration(milliseconds: 500));

    // mounted بتتأكد إن الشاشة لسه موجودة
    // لو المستخدم خرج من الشاشة أثناء الانتظار، نوقف الدالة
    // عشان مانستخدمش setState على شاشة اتقفلت.
    if (!mounted) return;

    // خلصنا Loading، فنرجع القيمة لـ false
    setState(() => _isLoading = false);

    // بننقل المستخدم للـ Dashboard
    // pushReplacementNamed: بيفتح الشاشة الجديدة ويستبدل الشاشة الحالية
    // بحيث المستخدم مايرجعش للـ Login عن طريق Back بالشكل المعتاد.
    Navigator.pushReplacementNamed(context, '/dashboard');
  }

  // Build: الدالة المسؤولة عن وصف ورسم الـ UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,

      // SafeArea بتمنع المحتوى من الدخول في مناطق زي النوتش أو الساعة.
      body: SafeArea(
        child: Center(
          // لو الشاشة صغيرة أو الكيبورد ظهر، نقدر نعمل Scroll
          // بدل ما يحصل Overflow.
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),

            // بنحدد أقصى عرض للمحتوى
            // عشان الفورم ما يتمددش زيادة على الشاشات الكبيرة.
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),

              // Column: ترتيب العناصر فوق بعض.
              // children: قائمة العناصر اللي هتظهر داخل الـ Column.
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // اللوجو
                  Container(
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: _primaryPlum.withValues(alpha: 0.06),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),

                    // Image.asset: بنعرض صورة موجودة داخل Assets المشروع
                    // errorBuilder: لو الصورة فشلت، بنعرض أيقونة بديلة.
                    child: Image.asset(
                      'assets/icons/Trackly Trans.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.trending_up_rounded,
                        color: _primaryPlum,
                        size: 34,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Trackly',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: _darkText,
                      letterSpacing: -0.5,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Welcome back',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: _darkText,
                    ),
                  ),

                  const SizedBox(height: 4),

                  const Text(
                    'Sign in to track your personal finances',
                    style: TextStyle(fontSize: 13.5, color: _mutedText),
                  ),

                  const SizedBox(height: 28),

                  // Container بيجمع محتوى الفورم في صندوق واحد.
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: _primaryPlum.withValues(alpha: 0.05),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),

                    // Form: بيجمع خانات الإدخال
                    // وبيسمح لنا نعمل Validation عليهم.
                    // بنربطه بالـ _formKey عشان نقدر نتحكم فيه.
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Username',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: _darkText,
                            ),
                          ),

                          const SizedBox(height: 8),

                          // TextFormField: خانة إدخال نص
                          TextFormField(
                            // الـ Controller بيسجل النص اللي المستخدم بيكتبه
                            controller: _usernameController,

                            // زر Enter في الكيبورد هيكون Next
                            // عشان المستخدم ينتقل للخانة اللي بعدها.
                            textInputAction: TextInputAction.next,

                            style: const TextStyle(
                              color: _darkText,
                              fontSize: 14.5,
                            ),

                            // بنستخدم Function مشتركة لتحديد شكل الخانة
                            decoration: _inputDecoration(
                              hint: 'e.g. omarmansour',
                            ),

                            // Validator: بيتحقق من النص اللي المستخدم دخله
                            // لو فاضي أو عبارة عن مسافات، يرجع رسالة خطأ
                            // لو سليم، يرجع null (يعني مفيش خطأ).
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter your username';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 18),

                          // Row: بيحط العناصر جنب بعض
                          // هنا بنحط عنوان Password وForgot جنب بعض.
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Password',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: _darkText,
                                ),
                              ),

                              // GestureDetector: بنقدر نحدد عنصر
                              // ونخليه يستجيب للضغط.
                              GestureDetector(
                                onTap: () {
                                  // SnackBar: رسالة مؤقتة بتظهر للمستخدم
                                  // لما يضغط Forgot.
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Password recovery coming soon',
                                      ),
                                    ),
                                  );
                                },
                                child: const Text(
                                  'Forgot?',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _primaryPlum,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          // TextFormField الخاص بالـ Password
                          TextFormField(
                            controller: _passwordController,

                            // بيتحكم في إخفاء أو إظهار النص
                            // مربوط بالمتغير _obscurePassword.
                            obscureText: _obscurePassword,

                            // زر Enter هيكون Done
                            textInputAction: TextInputAction.done,

                            // لو المستخدم ضغط Done من الكيبورد
                            // نشغل نفس دالة الـ Login.
                            onFieldSubmitted: (_) => _handleMockLogin(),

                            style: const TextStyle(
                              color: _darkText,
                              fontSize: 14.5,
                            ),

                            decoration: _inputDecoration(
                              hint: '••••••••',

                              // IconButton: زرار قابل للضغط
                              // موجود على يمين خانة الباسورد.
                              suffixIcon: IconButton(
                                icon: Icon(
                                  // Ternary Operator:
                                  // لو الباسورد مخفي، نعرض عين
                                  // لو ظاهر، نعرض عين مقفولة.
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: _mutedText,
                                  size: 20,
                                ),

                                // لما المستخدم يضغط على العين
                                // بنعكس قيمة _obscurePassword
                                // true تصبح false والعكس
                                // وsetState بتخلي Flutter يعيد رسم الشاشة.
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                            ),

                            // بنتأكد إن المستخدم كتب Password
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your password';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 20),

                          // Wrap: زي Row، لكن لو العناصر مش لاقية مساحة
                          // ممكن تنزل لسطر تاني بدل الـ Overflow.
                          Wrap(
                            alignment: WrapAlignment.center,
                            children: [
                              const Text(
                                "Don't have an account? ",
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: _mutedText,
                                ),
                              ),

                              // لما المستخدم يضغط Sign up
                              // بنفتح شاشة التسجيل.
                              GestureDetector(
                                onTap: () {
                                  Navigator.pushNamed(context, '/signup');
                                },
                                child: const Text(
                                  'Sign up',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: _primaryPlum,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // SizedBox بيحدد حجم الزرار
                          SizedBox(
                            width: double.infinity,
                            height: 50,

                            // ElevatedButton: زرار قابل للضغط
                            child: ElevatedButton(
                              // لو فيه Loading، نعطل الزرار
                              // لو مفيش، الضغط يشغل دالة الـ Login.
                              onPressed: _isLoading ? null : _handleMockLogin,

                              style: ElevatedButton.styleFrom(
                                backgroundColor: _primaryPlum,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),

                              // Ternary Operator:
                              // لو فيه Loading نعرض دائرة التحميل
                              // لو مفيش نعرض كلمة Log in.
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Log in',
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 48),

                  // Footer: عناصر توضيحية أسفل الشاشة
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: const [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 15,
                        color: _mutedText,
                      ),
                      Text(
                        'Secure manual finance tracking',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: _mutedText,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 4),

                  Text(
                    'End-to-end private • No credentials synced',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: _mutedText.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Function مشتركة بتحدد شكل خانات الإدخال
  // بدل ما نكرر نفس الـ InputDecoration في كل خانة.
  //
  // required String hint:
  // لازم نمرر Hint لكل خانة.
  //
  // Widget? suffixIcon:
  // عنصر اختياري، زي زرار العين في Password.
  InputDecoration _inputDecoration({required String hint, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: _mutedText.withValues(alpha: 0.55),
        fontSize: 14,
      ),

      // بنحدد هل الخانة لها خلفية
      filled: true,
      fillColor: _inputFill,

      // لو فيه أيقونة إضافية، تظهر على يمين الخانة
      suffixIcon: suffixIcon,

      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

      // شكل الحدود العادية للخانة
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),

      // شكل الحدود لما المستخدم يضغط على الخانة
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _primaryPlum, width: 1.3),
      ),

      // شكل الحدود لما الـ Validation يطلع خطأ
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.red.shade400, width: 1.2),
      ),

      // شكل الحدود لو الخانة عليها Focus وفيها خطأ
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.red.shade600, width: 1.4),
      ),
    );
  }
}
