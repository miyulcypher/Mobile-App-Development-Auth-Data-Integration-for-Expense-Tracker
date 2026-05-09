import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: AuthGate(),
  )
  );
}

const String myDbUrl = 'https://assignment3-303da-default-rtdb.asia-southeast1.firebasedatabase.app/';



class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.hasData) return const WelcomePage();
        return const LoginRegisterPage();
      },
    );
  }
}

class LoginRegisterPage extends StatefulWidget {
  const LoginRegisterPage({super.key});

  @override
  State<LoginRegisterPage> createState() => _LoginRegisterPageState();
}

class _LoginRegisterPageState extends State<LoginRegisterPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _username = TextEditingController();
  bool _isLogin = true;

  get FireBaseDataBase => null;

  Future<void> _submit() async {
    final emailText = _email.text.trim();
    final passwordText = _password.text.trim();
    final usernameText = _username.text.trim();

    try {
      if (_isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: emailText,
          password: passwordText,
        );
      } else {
        UserCredential cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: emailText,
          password: passwordText,
        );

        DatabaseReference dbRef = FirebaseDatabase.instanceFor(
          app: Firebase.app(),
          databaseURL: myDbUrl,
        ).ref("users/${cred.user!.uid}");

        await dbRef.set({
          "username": usernameText,
          "email": emailText,
          "password": passwordText,
          "createdAt": ServerValue.timestamp,
        });

        await FirebaseAuth.instance.signOut();

        if (!mounted) return;

        setState(() {
          _isLogin = true;
        },
        );
      }
    } on FirebaseAuthException catch (e) {
      _showMessage(e.message ?? "An error occurred");
    }
  }


  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: const Color(0xffB5C99A),
      appBar: AppBar(backgroundColor: Color(0xffB5C99A),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
              decoration: BoxDecoration(
                color: const Color(0xffB3CFE5),
                borderRadius: BorderRadius.circular(50),
                border: Border.all(color: Colors.black, width: 2),
              ),
              child: Text(
                _isLogin ? "Sign In" : "Sign Up",
                style: const TextStyle(fontSize: 28, fontFamily: 'Serif'),
              ),
            ),
            const SizedBox(height: 50),

            if (!_isLogin) ...[
              TextField(
                controller: _username,
                decoration: InputDecoration(labelText: "Username"),
              ),
              const SizedBox(height: 20),
            ],

            TextField(
              controller: _email,
              decoration: InputDecoration(labelText: "Email"),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(labelText: "Password"),
            ),
            const SizedBox(height: 40),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff7F7F7F),
              ),
              onPressed: _submit,
              child: Text(
                _isLogin ? "Sign In" : "Register",
                style: const TextStyle(color: Colors.white, fontSize: 22),
              ),
            ),
            const SizedBox(height: 30),

            Text(
              _isLogin ? "Don't have an account?" : "Already have an account?",
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 10),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff7F7F7F),
              ),
              onPressed: () => setState(() => _isLogin = !_isLogin),
              child: Text(
                _isLogin ? "Sign Up Now" : "Sign In Now",
                style: const TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension on double {
  String? get message => null;
}


class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  int _currentIndex = 0;

  final _amountController = TextEditingController();
  final _dateController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    _dateController.dispose();
    super.dispose();
  }

Future<void> _saveExpense() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final amount = _amountController.text.trim();
    final date = _dateController.text.trim();

    if (amount.isEmpty || date.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill in the amount and date.")),
      );
      return;
    }

    final expensesRef = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: myDbUrl,
    ).ref("users/${user.uid}/expenses");

    try {
      await expensesRef.push().set({
        "amount": amount,
        "date": date,
        "timestamp": ServerValue.timestamp,
      }
      );

      _amountController.clear();
      _dateController.clear();

      setState(() {
        _currentIndex = 0;
      }
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to save: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> _pages = [
      _buildHomeContent(),
      _buildAddExpenseContent(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xffB5C99A),
      body: SafeArea(child: _pages[_currentIndex]),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildHomeContent() {
    final user = FirebaseAuth.instance.currentUser;
    final expensesRef = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: myDbUrl,
    ).ref("users/${user?.uid}/expenses");

    return Column(
      children: [
        _buildHeader(),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xff023859),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: const Text("Your Expenses :", style: TextStyle(color: Colors.white, fontSize: 18)),
        ),
        Expanded(
          child: StreamBuilder<DatabaseEvent>(
            stream: expensesRef.onValue,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasData && snapshot.data?.snapshot.value != null) {
                Map<dynamic, dynamic> expenses = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
                List<Map<dynamic, dynamic>> items = [];
                expenses.forEach((key, value) {
                  items.add(value);
                });

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    var item = items[index];
                    return _buildExpenseCard(
                      item['date'] ?? "N/A",
                      item['amount']?.toString() ?? "0.00",
                    );
                  },
                );
              }
              return const Center(child: Text("No expenses found.", style: TextStyle(color: Colors.white)));
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAddExpenseContent() {
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildHeader(),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                _buildFormTextField(_amountController, "Amount (RM)", TextInputType.number),
                const SizedBox(height: 15),
                _buildFormTextField(_dateController, "Date (e.g., 10/05/2026)", TextInputType.datetime),
                const SizedBox(height: 15),
                ElevatedButton(
                  onPressed: _saveExpense,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff023859),
                    padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  child: const Text("ADD EXPENSE", style: TextStyle(color: Colors.white, fontSize: 18)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormTextField(TextEditingController controller, String label, TextInputType type) {
    return TextField(
      controller: controller,
      keyboardType: type,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
      decoration: BoxDecoration(
        color: const Color(0xffB3CFE5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xff000000), width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _currentIndex == 0 ? "Home" : "Add Expenses",
            style: const TextStyle(fontSize: 32, fontFamily: 'Serif'),
          ),
          TextButton.icon(
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.arrow_forward, color: Colors.black),
            label: const Text("Log Out", style: TextStyle(color: Colors.black, decoration: TextDecoration.underline)),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseCard(String dateTime, String amount) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xff849DBB),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.black, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(dateTime, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 10),
          Center(child: Text("RM $amount", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: const BoxDecoration(
        color: Color(0xffF5F5F5),
        borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
        border: Border(top: BorderSide(color: Colors.black, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          GestureDetector(
            onTap: () => setState(() => _currentIndex = 0),
            child: _navItem(Icons.home_outlined, "HOME", _currentIndex == 0),
          ),
          GestureDetector(
            onTap: () => setState(() => _currentIndex = 1),
            child: _navItem(Icons.add, "ADD\nEXPENSES", _currentIndex == 1),
          ),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, bool isSelected) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.black, width: 2),
            color: isSelected ? const Color(0xffB3CFE5) : Colors.white,
            boxShadow: [if (!isSelected) const BoxShadow(blurRadius: 4, offset: Offset(0, 4))],
          ),
          child: Icon(icon, size: 35),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 10,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
          ),
        ),
      ],
    );
  }
}