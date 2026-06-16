import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/providers/form_provider.dart';
import '../../core/models/form_data_model.dart';
import '../../core/models/sync_status.dart';
import '../../data/local/database_helper.dart';
import '../../data/local/local_data_source.dart';
import '../../data/remote/api_service.dart';
import '../../core/services/sync_service.dart';

class OfflineFormPage extends StatefulWidget {
  const OfflineFormPage({super.key});

  @override
  State<OfflineFormPage> createState() => _OfflineFormPageState();
}

class _OfflineFormPageState extends State<OfflineFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  late FormProvider _formProvider;

  @override
  void initState() {
    super.initState();
    final dbHelper = DatabaseHelper();
    final localDataSource = LocalDataSource(dbHelper);
    final apiService = ApiService();
    final syncService = SyncService(localDataSource, apiService);

    _formProvider = FormProvider(
      localDataSource: localDataSource,
      syncService: syncService,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _formProvider.dispose();
    super.dispose();
  }

  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      final newForm = FormDataModel(
        title: _titleController.text,
        description: _descController.text,
      );

      _formProvider.saveForm(newForm);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Form saved locally (will sync automatically)'),
        ),
      );

      _titleController.clear();
      _descController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _formProvider,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Offline Sync Form'),
          actions: [
            IconButton(
              icon: const Icon(Icons.sync),
              onPressed: () {
                _formProvider.syncUnsyncedForms();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Manual sync triggered')),
                );
              },
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(labelText: 'Title'),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                      ),
                      maxLines: 3,
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _submitForm,
                      child: const Text('Submit Form'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 48),
              const Text(
                'Saved Forms',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Expanded(
                child: Consumer<FormProvider>(
                  builder: (context, provider, child) {
                    final forms = provider.forms;
                    if (forms.isEmpty) {
                      return const Center(
                        child: Text('No forms saved locally.'),
                      );
                    }
                    return ListView.builder(
                      itemCount: forms.length,
                      itemBuilder: (context, index) {
                        final form = forms[index];
                        return ListTile(
                          title: Text(form.title),
                          subtitle: Text(form.description),
                          trailing: _buildSyncIcon(form.syncStatus),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSyncIcon(SyncStatus status) {
    switch (status) {
      case SyncStatus.synced:
        return const Icon(Icons.check_circle, color: Colors.green);
      case SyncStatus.pending:
        return const Icon(Icons.sync_problem, color: Colors.orange);
      case SyncStatus.inProgress:
        return const Icon(Icons.sync, color: Colors.blue);
      case SyncStatus.failed:
        return const Icon(Icons.error, color: Colors.red);
      case SyncStatus.cancelled:
        return const Icon(Icons.cancel, color: Colors.grey);
    }
  }
}
