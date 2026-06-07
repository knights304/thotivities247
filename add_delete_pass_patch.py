from pathlib import Path

p = Path("lib/main.dart")
s = p.read_text()

if "passDeleteApiUrl" not in s:
    s = s.replace(
"""  static const String passListApiUrl =
      'https://thotivites247-api.thot2thoughts.workers.dev/api/pass/list';

""",
"""  static const String passListApiUrl =
      'https://thotivites247-api.thot2thoughts.workers.dev/api/pass/list';

  static const String passDeleteApiUrl =
      'https://thotivites247-api.thot2thoughts.workers.dev/api/pass/delete';

"""
    )

if "Future<void> deleteSpinPass" not in s:
    s = s.replace(
"  Future<void> openCreatePassDialog",
"""  Future<void> deleteSpinPass(SpinPass pass) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Spin Pass?'),
        content: Text('Delete pass ${pass.passId}? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete),
            label: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await http.post(
        Uri.parse(passDeleteApiUrl),
        headers: {
          'Content-Type': 'application/json',
          'X-Publish-Token': publishToken,
        },
        body: jsonEncode({'passId': pass.passId}),
      );

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode != 200 || data['success'] != true) {
        throw Exception(data['error'] ?? response.body);
      }

      setState(() {
        spinPasses = spinPasses.where((item) => item.passId != pass.passId).toList();
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted pass ${pass.passId}.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete pass failed: $error')),
      );
    }
  }

  Future<void> openCreatePassDialog"""
    )

if "Delete Pass" not in s:
    s = s.replace(
"""                          FilledButton.icon(
                            onPressed: () async {
                              await Share.share(pass.url, subject: 'Thotivites247 Spin Pass');
                            },
                            icon: const Icon(Icons.ios_share),
                            label: const Text('Share'),
                          ),""",
"""                          FilledButton.icon(
                            onPressed: () async {
                              await Share.share(pass.url, subject: 'Thotivites247 Spin Pass');
                            },
                            icon: const Icon(Icons.ios_share),
                            label: const Text('Share'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => deleteSpinPass(pass),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Delete Pass'),
                          ),"""
    )

p.write_text(s)
print("Delete Pass patch applied.")
