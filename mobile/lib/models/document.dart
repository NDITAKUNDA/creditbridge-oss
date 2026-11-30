import 'package:flutter/material.dart';

enum DocumentType {
  bankStatement,
  payslip,
  utilityBill,
  proofOfResidence,
  businessLicense,
  taxClearance,
  invoice,
  receipt,
  other,
}

enum DocumentStatus {
  pending,
  verified,
  rejected,
  processing,
}

class UploadedDocument {
  final String id;
  final String fileName;
  final String filePath;
  final DocumentType type;
  final DocumentStatus status;
  final DateTime uploadedAt;
  final DateTime? verifiedAt;
  final String? transactionType; // Optional: links to transaction type
  final String? notes;
  final int fileSize; // in bytes
  final String? rejectionReason;

  UploadedDocument({
    required this.id,
    required this.fileName,
    required this.filePath,
    required this.type,
    required this.status,
    required this.uploadedAt,
    this.verifiedAt,
    this.transactionType,
    this.notes,
    required this.fileSize,
    this.rejectionReason,
  });

  // Get document type display name
  String get typeDisplayName {
    switch (type) {
      case DocumentType.bankStatement:
        return 'Bank Statement';
      case DocumentType.payslip:
        return 'Payslip';
      case DocumentType.utilityBill:
        return 'Utility Bill';
      case DocumentType.proofOfResidence:
        return 'Proof of Residence';
      case DocumentType.businessLicense:
        return 'Business License';
      case DocumentType.taxClearance:
        return 'Tax Clearance';
      case DocumentType.invoice:
        return 'Invoice';
      case DocumentType.receipt:
        return 'Receipt';
      case DocumentType.other:
        return 'Other';
    }
  }

  // Get status color
  Color get statusColor {
    switch (status) {
      case DocumentStatus.verified:
        return const Color(0xFF10B981); // Success green
      case DocumentStatus.pending:
        return const Color(0xFFF59E0B); // Warning orange
      case DocumentStatus.rejected:
        return const Color(0xFFEF4444); // Danger red
      case DocumentStatus.processing:
        return const Color(0xFF3B82F6); // Info blue
    }
  }

  // Get status text
  String get statusText {
    switch (status) {
      case DocumentStatus.verified:
        return 'Verified';
      case DocumentStatus.pending:
        return 'Pending Review';
      case DocumentStatus.rejected:
        return 'Rejected';
      case DocumentStatus.processing:
        return 'Processing';
    }
  }

  // Get icon for document type
  IconData get typeIcon {
    switch (type) {
      case DocumentType.bankStatement:
        return Icons.account_balance;
      case DocumentType.payslip:
        return Icons.receipt_long;
      case DocumentType.utilityBill:
        return Icons.receipt;
      case DocumentType.proofOfResidence:
        return Icons.home;
      case DocumentType.businessLicense:
        return Icons.business;
      case DocumentType.taxClearance:
        return Icons.description;
      case DocumentType.invoice:
        return Icons.request_quote;
      case DocumentType.receipt:
        return Icons.receipt;
      case DocumentType.other:
        return Icons.insert_drive_file;
    }
  }

  // Format file size
  String get formattedFileSize {
    if (fileSize < 1024) {
      return '$fileSize B';
    } else if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }

  // JSON serialization
  factory UploadedDocument.fromJson(Map<String, dynamic> json) {
    return UploadedDocument(
      id: json['id'],
      fileName: json['fileName'],
      filePath: json['filePath'],
      type: DocumentType.values[json['type']],
      status: DocumentStatus.values[json['status']],
      uploadedAt: DateTime.parse(json['uploadedAt']),
      verifiedAt: json['verifiedAt'] != null
          ? DateTime.parse(json['verifiedAt'])
          : null,
      transactionType: json['transactionType'],
      notes: json['notes'],
      fileSize: json['fileSize'],
      rejectionReason: json['rejectionReason'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fileName': fileName,
      'filePath': filePath,
      'type': type.index,
      'status': status.index,
      'uploadedAt': uploadedAt.toIso8601String(),
      'verifiedAt': verifiedAt?.toIso8601String(),
      'transactionType': transactionType,
      'notes': notes,
      'fileSize': fileSize,
      'rejectionReason': rejectionReason,
    };
  }

  // Copy with method
  UploadedDocument copyWith({
    String? id,
    String? fileName,
    String? filePath,
    DocumentType? type,
    DocumentStatus? status,
    DateTime? uploadedAt,
    DateTime? verifiedAt,
    String? transactionType,
    String? notes,
    int? fileSize,
    String? rejectionReason,
  }) {
    return UploadedDocument(
      id: id ?? this.id,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      type: type ?? this.type,
      status: status ?? this.status,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      transactionType: transactionType ?? this.transactionType,
      notes: notes ?? this.notes,
      fileSize: fileSize ?? this.fileSize,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }
}
