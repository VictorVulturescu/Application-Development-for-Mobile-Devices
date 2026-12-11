import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'todos/bloc/todo_bloc.dart';
import 'todos/bloc/todo_event.dart';
import 'todos/todo_repository.dart';
import 'todos/screens/todo_screen.dart';

import 'models/user.dart';
import 'models/bank_account.dart';
import 'models/library.dart';
import 'models/library_item.dart';
import 'models/book.dart';
import 'models/magazine.dart';
import 'auth/auth_gate.dart';
import 'auth/auth_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    await Firebase.initializeApp(options: options);
    await GoogleSignIn.instance.initialize(clientId: options.iosClientId);
    runApp(
      MyApp(auth: AuthService(googleConfigured: options.iosClientId != null)),
    );
  } catch (error, stack) {
    debugPrint('Authentication initialization failed: $error\n$stack');
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('Unable to start ADMD. Please restart the app.'),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.auth});

  final AuthService auth;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ADMD',
      theme: ThemeData(colorSchemeSeed: Colors.blue),
      home: AuthGate(
        auth: auth,
        homeBuilder: (_) => BlocProvider(
          lazy: false,
          create: (_) => TodoBloc(TodoRepository())..add(LoadTodos()),
          child: LabPage(auth: auth),
        ),
      ),
    );
  }
}

class LabPage extends StatefulWidget {
  const LabPage({super.key, this.auth});

  final AuthService? auth;

  @override
  State<LabPage> createState() => _LabPageState();
}

class _LabPageState extends State<LabPage> {
  final users = [
    User(name: 'Ana', age: 20, email: 'ana@example.com'),
    User(name: 'Mihai', age: 21),
    User(name: 'Maria'),
  ];
  final accounts = [
    BankAccount(holderName: 'Ana', balance: 150, bankBranch: 'Bucharest'),
    BankAccount(holderName: 'Mihai'),
  ];
  final library = Library();
  String? titleQuery;
  String? authorQuery;
  String message = '';
  bool _signingOut = false;

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      await widget.auth!.signOut();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not fully sign out. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  void initState() {
    super.initState();
    accounts[0].initializeAccount('RO001');
    library.addItem(
      Book(
        title: 'The Hobbit',
        author: 'J. R. R. Tolkien',
        publishDate: DateTime(1937, 9, 21),
        pageCount: 310,
        isbn: '9780007525492',
      ),
    );
    library.addItem(Book(title: 'Dart Notes'));
    library.addItem(
      Magazine(
        title: 'Science Monthly',
        issueNumber: 12,
        publisher: 'Student Press',
        publishDate: DateTime.now().subtract(const Duration(days: 30)),
      ),
    );
  }

  String titles(List<LibraryItem> items) {
    return items.isEmpty
        ? 'No results'
        : items.map((item) => item.title).join(', ');
  }

  String dateText(DateTime? date) {
    if (date == null) return 'Not provided';
    return '${date.day}/${date.month}/${date.year}';
  }

  String itemDetails(LibraryItem item) {
    String details =
        'Author: ${item.author ?? 'Not provided'}\n'
        'Published: ${dateText(item.publishDate)}';
    if (item is Book) {
      details +=
          '\nPages: ${item.pageCount ?? 'Not provided'}'
          '\nISBN: ${item.isbn ?? 'Not provided'}';
    } else if (item is Magazine) {
      details +=
          '\nIssue: ${item.issueNumber ?? 'Not provided'}'
          '\nPublisher: ${item.publisher ?? 'Not provided'}';
    }
    return '$details\nBorrower: ${item.borrower?.name ?? 'Available'}'
        '\nDue: ${dateText(item.dueDate)}';
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ADMD'),
          actions: [
            if (widget.auth != null)
              TextButton.icon(
                onPressed: _signingOut ? null : _signOut,
                icon: const Icon(Icons.logout),
                label: Text(_signingOut ? 'Signing out…' : 'Sign out'),
              ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Users'),
              Tab(text: 'Accounts'),
              Tab(text: 'Library'),
              Tab(text: 'Todo'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView.builder(
              itemCount: users.length,
              itemBuilder: (context, index) {
                final user = users[index];
                return ListTile(
                  title: Text(user.name),
                  subtitle: Text(
                    'Age: ${user.getDisplayAge()}\n'
                    'Email: ${user.email ?? 'Not provided'}',
                  ),
                );
              },
            ),
            ListView.builder(
              itemCount: accounts.length,
              itemBuilder: (context, index) {
                final account = accounts[index];
                return ListTile(
                  title: Text(account.holderName),
                  subtitle: Text(
                    'Balance: ${account.balance.toStringAsFixed(2)} RON\n'
                    'Branch: ${account.bankBranch ?? 'N/A'}\n'
                    'Account: ${account.isAccountNumberSet() ? account.accountNumber : 'Not initialized'}',
                  ),
                );
              },
            ),
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Borrowing as Ana. Loan duration: 14 days.'),
                for (final item in library.items) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(item.title),
                    subtitle: Text(itemDetails(item)),
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () {
                          setState(() {
                            final success = library.borrowItem(
                              item,
                              users[0],
                              DateTime.now().add(const Duration(days: 14)),
                            );
                            message = success
                                ? 'Borrowed ${item.title}.'
                                : 'Already borrowed.';
                          });
                        },
                        child: const Text('Borrow'),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            final success = library.returnItem(item);
                            message = success
                                ? 'Returned ${item.title}.'
                                : 'Item is not borrowed.';
                          });
                        },
                        child: const Text('Return'),
                      ),
                    ],
                  ),
                  const Divider(),
                ],
                Text(message),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search by title',
                  ),
                  onChanged: (value) => setState(() => titleQuery = value),
                ),
                Text(titles(library.searchByTitle(titleQuery))),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Author (full name)',
                  ),
                  onChanged: (value) => setState(() => authorQuery = value),
                ),
                Text(titles(library.getItemsByAuthor(authorQuery))),
                const SizedBox(height: 16),
                const Text('Published in the last 365 days:'),
                Text(
                  titles(
                    library.getRecentItems(
                      DateTime.now().subtract(const Duration(days: 365)),
                    ),
                  ),
                ),
              ],
            ),
            const TodoScreen(),
          ],
        ),
      ),
    );
  }
}
