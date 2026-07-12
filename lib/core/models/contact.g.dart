// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'contact.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ContactAdapter extends TypeAdapter<Contact> {
  @override
  final int typeId = 4;

  @override
  Contact read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Contact(
      id: fields[0] as String,
      name: fields[1] as String,
      knownNumbers: (fields[2] as List).cast<String>(),
      contactType: fields[3] as String,
      operator: fields[4] as String,
      note: fields[5] as String?,
      firstSeen: fields[6] as DateTime,
      lastSeen: fields[7] as DateTime,
      isArchived: fields[8] as bool,
      settlementOffsetCents: fields[9] as int,
    );
  }

  @override
  void write(BinaryWriter writer, Contact obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.knownNumbers)
      ..writeByte(3)
      ..write(obj.contactType)
      ..writeByte(4)
      ..write(obj.operator)
      ..writeByte(5)
      ..write(obj.note)
      ..writeByte(6)
      ..write(obj.firstSeen)
      ..writeByte(7)
      ..write(obj.lastSeen)
      ..writeByte(8)
      ..write(obj.isArchived)
      ..writeByte(9)
      ..write(obj.settlementOffsetCents);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ContactAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
