import 'package:flutter/services.dart';

class PickedBankFile {
  final String name;
  final String content;

  const PickedBankFile(this.name, this.content);
}

abstract class BankStorage {
  Future<List<String>> listImported();

  Future<String?> read(String id);

  Future<void> write(String id, String json);

  Future<void> delete(String id);

  Future<String?> readIndex();
  Future<void> writeIndex(String json);

  Future<PickedBankFile?> pickFile();
}

class PlatformBankStorage implements BankStorage {
  static const MethodChannel _channel = MethodChannel('langobei/bank');

  const PlatformBankStorage();

  @override
  Future<List<String>> listImported() async {
    final ids =
        await _channel.invokeMethod<List<Object?>>('listBanks') ?? const [];
    return [
      for (final id in ids)
        if (id is String) id,
    ];
  }

  @override
  Future<String?> read(String id) async =>
      await _channel.invokeMethod<String>('readBank', {'id': id});

  @override
  Future<void> write(String id, String json) async {
    await _channel.invokeMethod<void>('writeBank', {'id': id, 'content': json});
  }

  @override
  Future<void> delete(String id) async {
    await _channel.invokeMethod<void>('deleteBank', {'id': id});
  }

  @override
  Future<String?> readIndex() async =>
      await _channel.invokeMethod<String>('readIndex');

  @override
  Future<void> writeIndex(String json) async {
    await _channel.invokeMethod<void>('writeIndex', {'content': json});
  }

  @override
  Future<PickedBankFile?> pickFile() async {
    final data = await _channel.invokeMapMethod<String, Object?>(
      'pickBankFile',
    );
    if (data == null) return null;
    final content = data['content'];
    if (content is! String) return null;
    final name = data['name'];
    return PickedBankFile(
      name is String && name.trim().isNotEmpty ? name.trim() : 'imported.json',
      content,
    );
  }
}

class MemoryBankStorage implements BankStorage {
  final Map<String, String> banks = {};
  String? index;
  PickedBankFile? pickResult;
  int pickCalls = 0;

  @override
  Future<List<String>> listImported() async => banks.keys.toList()..sort();

  @override
  Future<String?> read(String id) async => banks[id];

  @override
  Future<void> write(String id, String json) async {
    banks[id] = json;
  }

  @override
  Future<void> delete(String id) async {
    banks.remove(id);
  }

  @override
  Future<String?> readIndex() async => index;

  @override
  Future<void> writeIndex(String json) async {
    index = json;
  }

  @override
  Future<PickedBankFile?> pickFile() async {
    pickCalls++;
    return pickResult;
  }
}
