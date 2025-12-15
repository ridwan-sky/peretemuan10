import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Pastikan import ini ada
import 'package:flutter/foundation.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, home: Authwrapper());
  }
}

class Authwrapper extends StatelessWidget {
  const Authwrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const CircularProgressIndicator();
        }
        if (snapshot.hasData) {
          return const Homepage();
        }
        return const TampilanLogin();
      },
    );
  }
}

class TampilanLogin extends StatefulWidget {
  const TampilanLogin({super.key});

  @override
  State<TampilanLogin> createState() => _TampilanLoginState();
}

class _TampilanLoginState extends State<TampilanLogin> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final auth = FirebaseAuth.instance;

  Future<void> _login() async {
    try {
      await auth.signInWithEmailAndPassword(
        email: emailController.text,
        password: passwordController.text,
      );
    } on FirebaseAuthException catch (e) {
      if (!context.mounted) return; // Guard against context use after async gap
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message ?? "Login Gagal")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: "Email"),
            ),
            TextField(
              controller: passwordController,
              decoration: const InputDecoration(labelText: "Password"),
              obscureText: true,
            ),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: _login, child: const Text("Login")),
          ],
        ),
      ),
    );
  }
}

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  final tugas = TextEditingController();
  final auth = FirebaseAuth.instance;
  final firestore = FirebaseFirestore.instance;

  // 1. Fungsi untuk menambahkan tugas baru (dengan status awal isDone: false)
  void _tambahtugas() {
    final user = auth.currentUser;
    if (user != null && tugas.text.isNotEmpty) {
      firestore.collection('user').doc(user.uid).collection('todo').add({
        'tugas': tugas.text,
        'createAt': Timestamp.now(),
        'isDone': false, // <-- Tambahkan status isDone
      });
      tugas.clear();
    }
  }

  // 2. Fungsi untuk mengubah status isDone (selesai/belum selesai)
  void _toggleDone(DocumentReference todoRef, bool currentValue) {
    todoRef.update({'isDone': !currentValue});
  }

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu To-do List'),
        actions: [
          IconButton(onPressed: auth.signOut, icon: const Icon(Icons.logout)),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: firestore
                  .collection('user')
                  .doc(user.uid)
                  .collection('todo')
                  .orderBy('createAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('Data Kosong'));
                }

                final docs = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final DocumentSnapshot doc = docs[index];
                    final bool isDone =
                        doc['isDone'] ?? false; // Ambil nilai isDone

                    return Card(
                      child: ListTile(
                        leading: Checkbox(
                          // <-- Widget Checkbox ditambahkan di 'leading'
                          value: isDone,
                          onChanged: (bool? newValue) {
                            if (newValue != null) {
                              _toggleDone(
                                doc.reference,
                                isDone,
                              ); // Panggil fungsi toggle
                            }
                          },
                        ),
                        title: Text(
                          doc['tugas'],
                          style: TextStyle(
                            // Tambahkan dekorasi garis jika tugas sudah selesai
                            decoration: isDone
                                ? TextDecoration.lineThrough
                                : null,
                            color: isDone ? Colors.grey : null,
                          ),
                        ),
                        trailing: IconButton(
                          onPressed: doc.reference.delete,
                          icon: const Icon(Icons.delete),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(25),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: tugas,
                    decoration: const InputDecoration(
                      labelText: 'Masukan Tugas Baru',
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _tambahtugas,
                  icon: const Icon(Icons.send), // Mengganti ikon menjadi send
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
