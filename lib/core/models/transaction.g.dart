// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transaction.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class TransactionAdapter extends TypeAdapter<Transaction> {
  @override
  final int typeId = 0;

  @override
  Transaction read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Transaction(
      id: fields[0] as String,
      amount: fields[1] as int,
      type: fields[2] as String,
      categoryId: fields[3] as String,
      date: fields[4] as DateTime,
      description: fields[5] as String,
      source: fields[6] as String,
      rawSms: fields[7] as String?,
      operator: fields[8] as String,
      fees: fields[9] as int,
      balanceAfter: fields[10] as int?,
      transactionId: fields[11] as String?,
      contactId: fields[12] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, Transaction obj) {
    writer
      ..writeByte(13)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.amount)
      ..writeByte(2)
      ..write(obj.type)
      ..writeByte(3)
      ..write(obj.categoryId)
      ..writeByte(4)
      ..write(obj.date)
      ..writeByte(5)
      ..write(obj.description)
      ..writeByte(6)
      ..write(obj.source)
      ..writeByte(7)
      ..write(obj.rawSms)
      ..writeByte(8)
      ..write(obj.operator)
      ..writeByte(9)
      ..write(obj.fees)
      ..writeByte(10)
      ..write(obj.balanceAfter)
      ..writeByte(11)
      ..write(obj.transactionId)
      ..writeByte(12)
      ..write(obj.contactId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
