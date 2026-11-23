// lib/pages/selfinfo.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'global.dart';

enum _Mode { choose, login, register }

class Selfinfo extends StatefulWidget {
  @override
  State<Selfinfo> createState() => _SelfinfoState();
}

class _SelfinfoState extends State<Selfinfo> {
  // Shared
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Register-only
  final _nameController = TextEditingController();
  final _surnameController = TextEditingController();
  final _dobController = TextEditingController();
  DateTime? _selectedDate;

  _Mode _mode = _Mode.choose;
  bool _busy = false;
  String? _error;
  String _status = 'Idle';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _surnameController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  // ---------- UI helpers ----------
  void _log(String m) {
    debugPrint('[Selfinfo] $m');
    if (!mounted) return;
    setState(() => _status = m);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dobController.text = "${picked.day}/${picked.month}/${picked.year}";
      });
    }
  }

  // ---------- Firestore helpers ----------
  Future<void> _upsertPatientDocOnRegister(String uid) async {
    final first = _nameController.text.trim();
    final last = _surnameController.text.trim();
    final name = "$first $last";
    await FirebaseFirestore.instance.collection('patients').doc(uid).set({
      'name': name,
      'firstName': first,
      'lastName': last,
      'email': _emailController.text.trim(),
      'dob': _selectedDate != null ? Timestamp.fromDate(_selectedDate!) : null,
      // defaults the web expects
      'kind': 'esotropia',
      'severity': 'Mild',
      'dailyGoal': 3,
      'progression': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _refreshGlobalsFromFirestore(String uid) async {
    final doc =
        await FirebaseFirestore.instance.collection('patients').doc(uid).get();

    if (doc.exists) {
      final d = doc.data() ?? {};

      // existing
      globalName = (d['firstName'] ?? '') as String;
      globalSurname = (d['lastName'] ?? '') as String;
      globalDOB =
          (d['dob'] is Timestamp) ? (d['dob'] as Timestamp).toDate() : null;

      // NEW: map AxisCode -> eyetype, eyeSide -> eyeside, pd -> pd
      // fallbacks are defensive only; primary keys are exact as requested
      final axisCode = (d['AxisCode'] ?? d['axisCode'] ?? '').toString();
      final eyeSide = (d['eyeSide'] ?? d['EyeSide'] ?? '').toString();
      final pdField = d['pd'];

      eyetype = axisCode.isNotEmpty ? axisCode : eyetype; // keep old if missing
      eyeside = eyeSide.isNotEmpty ? eyeSide : eyeside;
      if (pdField != null) {
        if (pdField is num) {
          pd = pdField.toString();
        } else {
          pd = pdField.toString();
        }
      }

      debugPrint('[Selfinfo] Synced globals -> '
          'eyetype=$eyetype eyeside=$eyeside pd=$pd name=$globalName $globalSurname');
    } else {
      globalName = '';
      globalSurname = '';
      globalDOB = null;
    }
  }

  // ---------- Error mapping ----------
  String _authMessage(FirebaseAuthException e, {bool forLogin = false}) {
    switch (e.code) {
      case 'invalid-email':
        return 'Invalid email';
      case 'wrong-password':
      case 'invalid-credential':
      case 'user-not-found':
        return forLogin ? 'Wrong email or password' : 'Wrong email or password';
      case 'email-already-in-use':
        return 'Email already registered';
      case 'operation-not-allowed':
        return 'Email/password sign-in is disabled';
      case 'admin-restricted-operation':
        return 'Sign-ups via SDK are disabled';
      case 'too-many-requests':
        return 'Too many requests. Try again later';
      default:
        return e.message ?? e.code;
    }
  }

  // ---------- Actions ----------
  Future<void> _doLogin() async {
    final email = _emailController.text.trim();
    final pass = _passwordController.text;

    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Enter email and password');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    _log('Signing in');

    try {
      if (FirebaseAuth.instance.currentUser != null) {
        await FirebaseAuth.instance.signOut();
      }
      final cred = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: pass)
          .timeout(const Duration(seconds: 20));

      // refresh globals including eyetype/eyeside/pd
      await _refreshGlobalsFromFirestore(cred.user!.uid);

      if (!mounted) return;

      // Two snackbars: login + data sync
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Sign-in successful')));
      await Future.delayed(const Duration(milliseconds: 200));
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Data sync success')));

      Navigator.pushNamed(context, '/HubPage');
    } on TimeoutException {
      setState(() => _error = 'Network timeout. Check connection.');
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _authMessage(e, forLogin: true));
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _status = 'Idle';
        });
      }
    }
  }

  Future<void> _doRegister() async {
    final first = _nameController.text.trim();
    final last = _surnameController.text.trim();
    final email = _emailController.text.trim();
    final pass = _passwordController.text;

    if (first.isEmpty ||
        last.isEmpty ||
        _selectedDate == null ||
        email.isEmpty ||
        pass.isEmpty) {
      setState(() => _error = 'Fill all fields');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    _log('Creating account');

    try {
      if (FirebaseAuth.instance.currentUser != null) {
        await FirebaseAuth.instance.signOut();
      }
      final cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: pass)
          .timeout(const Duration(seconds: 25));

      await _upsertPatientDocOnRegister(cred.user!.uid);

      // immediate UI values
      globalName = first;
      globalSurname = last;
      globalDOB = _selectedDate;

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Account created')));
      Navigator.pushNamed(context, '/Register');
    } on TimeoutException {
      setState(() => _error = 'Network timeout. Check connection.');
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _authMessage(e));
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _status = 'Idle';
        });
      }
    }
  }

  // ---------- Widgets ----------
  Widget _statusRow() {
    return Row(
      children: [
        const Text('Status: '),
        Expanded(
          child: Text(
            _status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _chooseView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          onPressed: () => setState(() => _mode = _Mode.login),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            side: const BorderSide(color: Colors.black),
          ),
          child: const Text('Log in'),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () => setState(() => _mode = _Mode.register),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            side: const BorderSide(color: Colors.black),
          ),
          child: const Text('Register'),
        ),
      ],
    );
  }

  Widget _loginView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(
            "Log in",
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24, fontWeight: FontWeight.bold, color: Colors.indigo),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: "Email",
            border: UnderlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _passwordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: "Password",
            border: UnderlineInputBorder(),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
        const SizedBox(height: 8),
        _statusRow(),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _mode = _Mode.choose;
                          _error = null;
                          _status = 'Idle';
                        }),
                child: const Text('Back'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _busy ? null : _doLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  side: const BorderSide(color: Colors.black),
                ),
                child: _busy
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Sign in'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _registerView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(
            "Register",
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24, fontWeight: FontWeight.bold, color: Colors.indigo),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: "First Name",
                border: UnderlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _surnameController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: "Last Name",
                border: UnderlineInputBorder(),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _pickDate,
          child: AbsorbPointer(
            child: TextField(
              controller: _dobController,
              decoration: const InputDecoration(
                labelText: "Date of Birth",
                border: UnderlineInputBorder(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: "Email",
            border: UnderlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _passwordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: "Password",
            border: UnderlineInputBorder(),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
        const SizedBox(height: 8),
        _statusRow(),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _mode = _Mode.choose;
                          _error = null;
                          _status = 'Idle';
                        }),
                child: const Text('Back'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _busy ? null : _doRegister,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  side: const BorderSide(color: Colors.black),
                ),
                child: _busy
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Register'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardChild = switch (_mode) {
      _Mode.choose => _chooseView(),
      _Mode.login => _loginView(),
      _Mode.register => _registerView(),
    };

    return Scaffold(
      body: Stack(children: [
        Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage("assets/images/strabismus2.png"),
              fit: BoxFit.cover,
            ),
          ),
        ),
        SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            const SizedBox(height: 80),
            const CircleAvatar(
              radius: 50,
              backgroundColor: Colors.white,
              child: Icon(Icons.person, size: 50, color: Colors.grey),
            ),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: cardChild,
            ),
          ]),
        ),
      ]),
    );
  }
}
