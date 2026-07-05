import 'package:cloud_firestore/cloud_firestore.dart';

import '/backend/backend.dart';

/// Role within a Paedia group.
enum GroupMemberRole { facilitator, member }

/// Extended group model with facilitator roles and mainstay mappings.
class PaediaGroup {
  const PaediaGroup({
    required this.id,
    required this.name,
    required this.memberIds,
    required this.reference,
    this.keyDates = const [],
    this.roles = const {},
    this.mainstays = const {},
  });

  final String id;
  final String name;
  final List<String> memberIds;
  final DocumentReference reference;
  final List<GroupKeyDate> keyDates;
  final Map<String, GroupMemberRole> roles;
  final Map<String, String> mainstays;

  bool isFacilitator(String uid) =>
      roles[uid] == GroupMemberRole.facilitator;

  String? mainstayFor(String memberUid) => mainstays[memberUid];

  factory PaediaGroup.fromRecord(GroupsRecord record) {
    final data = record.snapshotData;
    final rawDates = data['keyDates'];
    final keyDates = rawDates is List
        ? rawDates
            .map(GroupKeyDate.fromDynamic)
            .where((d) => d.label.isNotEmpty)
            .toList(growable: false)
        : const <GroupKeyDate>[];

    final rolesRaw = data['roles'];
    final roles = <String, GroupMemberRole>{};
    if (rolesRaw is Map) {
      for (final entry in rolesRaw.entries) {
        final roleName = entry.value?.toString() ?? 'member';
        roles[entry.key.toString()] = GroupMemberRole.values.byName(roleName);
      }
    }
    for (final memberId in record.usersIDs) {
      roles.putIfAbsent(memberId, () => GroupMemberRole.member);
    }

    final mainstaysRaw = data['mainstays'];
    final mainstays = <String, String>{};
    if (mainstaysRaw is Map) {
      for (final entry in mainstaysRaw.entries) {
        final mainstayUid = entry.value?.toString();
        if (mainstayUid != null && mainstayUid.isNotEmpty) {
          mainstays[entry.key.toString()] = mainstayUid;
        }
      }
    }

    return PaediaGroup(
      id: record.reference.id,
      name: record.groupName,
      memberIds: record.usersIDs,
      reference: record.reference,
      keyDates: keyDates,
      roles: roles,
      mainstays: mainstays,
    );
  }
}

class GroupKeyDate {
  const GroupKeyDate({required this.label, this.date});

  final String label;
  final DateTime? date;

  Map<String, dynamic> toMap() => {
        'label': label,
        if (date != null) 'date': Timestamp.fromDate(date!),
      };

  factory GroupKeyDate.fromDynamic(dynamic value) {
    if (value is! Map) {
      return const GroupKeyDate(label: '');
    }
    final map = Map<String, dynamic>.from(value);
    final rawDate = map['date'];
    DateTime? date;
    if (rawDate is Timestamp) {
      date = rawDate.toDate();
    } else if (rawDate is DateTime) {
      date = rawDate;
    }
    return GroupKeyDate(
      label: map['label']?.toString() ?? '',
      date: date,
    );
  }
}
