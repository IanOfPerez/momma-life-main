import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/core/utils/formatters.dart';
import 'package:mommolife/data/datasources/firestore_transactions_datasource.dart';
import 'package:mommolife/domain/entities/clinic_service.dart';
import 'package:mommolife/domain/entities/clinic_transaction.dart';
import 'package:mommolife/domain/entities/maternity_package.dart';
import 'package:mommolife/domain/entities/patient.dart';
import 'package:mommolife/web/widgets/ui/badge.dart';
import 'package:mommolife/web/widgets/ui/mommo_modal.dart';

/// One line in the open cart. Mutable quantity while editing; converted to an
/// immutable [TransactionItemSnapshot] (snapshot of the catalog at checkout)
/// when the transaction is saved.
class _CartItem {
  final String id;
  final String name;
  final num price;
  int quantity;
  final bool isPackage;
  final String? category;

  _CartItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
    this.isPackage = false,
    this.category,
  });

  num get total => price * quantity;
}

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  Patient? _selectedPatient;
  final TextEditingController _walkInController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _amountPaidController = TextEditingController();
  String _productFilter = 'All'; // All, Services, Packages
  String _paymentMethod = 'Cash';
  final List<_CartItem> _cart = [];
  String _searchQuery = '';
  bool _saving = false;

  @override
  void dispose() {
    _walkInController.dispose();
    _searchController.dispose();
    _referenceController.dispose();
    _amountPaidController.dispose();
    super.dispose();
  }

  num get _cartTotal => _cart.fold(0, (sum, item) => sum + item.total);

  bool get _isCash => _paymentMethod == 'Cash';

  num? get _changeAmount {
    if (!_isCash) return null;
    final paid = num.tryParse(_amountPaidController.text.trim());
    if (paid == null) return null;
    return paid - _cartTotal;
  }

  void _addToCart({
    required String id,
    required String name,
    required num price,
    String? category,
    bool isPackage = false,
  }) {
    setState(() {
      final index = _cart.indexWhere((item) => item.id == id && item.isPackage == isPackage);
      if (index != -1) {
        _cart[index].quantity++;
      } else {
        _cart.add(_CartItem(
            id: id, name: name, price: price, quantity: 1, isPackage: isPackage, category: category));
      }
    });
  }

  void _updateQuantity(int index, int delta) {
    setState(() {
      _cart[index].quantity += delta;
      if (_cart[index].quantity <= 0) {
        _cart.removeAt(index);
      }
    });
  }

  Future<void> _completeTransaction() async {
    final patientName = _selectedPatient?.name ??
        (_walkInController.text.trim().isNotEmpty
            ? _walkInController.text.trim()
            : '');
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Cart is empty. Please add services or packages.')),
      );
      return;
    }
    if (_selectedPatient == null && _walkInController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Select a patient or enter a walk-in name first.')),
      );
      return;
    }

    // Cash: validate amount paid
    num? amountPaid;
    num? changeAmount;
    if (_isCash) {
      amountPaid = num.tryParse(_amountPaidController.text.trim());
      if (amountPaid == null || amountPaid <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Enter a valid amount paid for cash transactions.')),
        );
        return;
      }
      if (amountPaid < _cartTotal) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Amount paid (${Formatters.currency(amountPaid)}) is less than total (${Formatters.currency(_cartTotal)}).')),
        );
        return;
      }
      changeAmount = amountPaid - _cartTotal;
    }

    final now = DateTime.now();
    final txn = ClinicTransaction(
      id: 'TXN-${now.millisecondsSinceEpoch.toString().substring(5)}',
      patientId: _selectedPatient?.id ??
          FirestoreTransactionsDataSource.walkInPatientId,
      patientName: patientName,
      items: _cart
          .map((i) => TransactionItemSnapshot(
                serviceId: i.id,
                name: i.name,
                price: i.price,
                quantity: i.quantity,
                isPackage: i.isPackage,
                category: i.category,
              ))
          .toList(),
      totalAmount: _cartTotal,
      paymentMethod: _paymentMethod,
      reference: _referenceController.text.trim().isNotEmpty
          ? _referenceController.text.trim()
          : null,
      datetime: now,
      createdAt: now,
      walkIn: _selectedPatient == null,
      amountPaid: amountPaid,
      changeAmount: changeAmount,
    );

    setState(() => _saving = true);
    try {
      await ref.read(transactionsRepositoryProvider).saveTransaction(txn);
      if (!mounted) return;
      setState(() {
        _cart.clear();
        _selectedPatient = null;
        _walkInController.clear();
        _amountPaidController.clear();
      });
      _showReceiptDialog(txn);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Failed to save transaction. Please try again.')),
        );
        debugPrint('saveTransaction error: $e');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showReceiptDialog(ClinicTransaction record) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.receipt_long, color: AdminColors.primary, size: 24),
            const SizedBox(width: 10),
            Text('Official Receipt / Invoice',
                style: GoogleFonts.fredoka(fontSize: 18, color: AdminColors.textPrimary)),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    Text('Telewik Maternity Clinic and Family Planning',
                        style: GoogleFonts.fredoka(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AdminColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text('Official Transaction Invoice',
                        style: GoogleFonts.nunito(
                            fontSize: 12, color: AdminColors.textMuted)),
                  ],
                ),
              ),
              const Divider(height: 24),
              _receiptRow('Transaction ID:', record.id),
              const SizedBox(height: 4),
              _receiptRow('Date & Time:',
                  DateFormat('MMM d, yyyy h:mm a').format(record.datetime)),
              const SizedBox(height: 4),
              _receiptRow('Patient / Client:', record.patientName),
              const SizedBox(height: 4),
              _receiptRow('Payment Method:', record.paymentMethod),
              if (record.reference != null) ...[
                const SizedBox(height: 4),
                _receiptRow('Reference No.:', record.reference!),
              ],
              if (record.amountPaid != null) ...[
                const SizedBox(height: 4),
                _receiptRow('Amount Paid:', Formatters.currency(record.amountPaid!)),
                const SizedBox(height: 4),
                _receiptRow('Change:', Formatters.currency(record.changeAmount ?? 0)),
              ],
              const Divider(height: 20),
              Text('PURCHASED ITEMS',
                  style: GoogleFonts.nunito(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AdminColors.textMuted,
                      letterSpacing: 0.5)),
              const SizedBox(height: 8),
              ...record.items.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('${item.name} (x${item.quantity})',
                              style: GoogleFonts.nunito(
                                  fontSize: 12, color: AdminColors.textSecondary)),
                        ),
                        Text(Formatters.currency(item.total),
                            style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AdminColors.textPrimary)),
                      ],
                    ),
                  )),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('TOTAL AMOUNT:',
                      style: GoogleFonts.fredoka(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AdminColors.primary)),
                  Text(Formatters.currency(record.totalAmount),
                      style: GoogleFonts.fredoka(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AdminColors.primary)),
                ],
              ),
              const SizedBox(height: 16),
              Center(
                child: Text('Thank you for trusting Telewik Maternity Clinic!',
                    style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: AdminColors.textMuted)),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Receipt printed successfully.')));
              Navigator.pop(context);
            },
            icon: const Icon(Icons.print, size: 16),
            label: const Text('Print Receipt'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _receiptRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textMuted)),
        Text(value,
            style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AdminColors.textPrimary)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final servicesAsync = ref.watch(servicesProvider);
    final packagesAsync = ref.watch(packagesProvider);
    final patientsAsync = ref.watch(patientsProvider);

    final services = servicesAsync.valueOrNull ?? const <ClinicService>[];
    final packages = packagesAsync.valueOrNull ?? const <MaternityPackage>[];
    final patients = patientsAsync.valueOrNull ?? const <Patient>[];

    final filteredServices = services.where((s) {
      if (_productFilter == 'Packages') return false;
      if (s.visibility == 'package-only') return false;
      if (_searchQuery.isEmpty) return true;
      return s.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (s.category ?? '').toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    final filteredPackages = packages.where((p) {
      if (_productFilter == 'Services') return false;
      if (_searchQuery.isEmpty) return true;
      return p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (p.description ?? '').toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Transactions',
              style: GoogleFonts.fredoka(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: AdminColors.textPrimary)),
          const SizedBox(height: 16),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left Column: Catalog & Patient selection
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      // Patient selector & Search Bar
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AdminColors.cardBorder),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<Patient?>(
                                initialValue: _selectedPatient,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'Select Patient (Optional / Registered)',
                                  labelStyle: GoogleFonts.nunito(fontSize: 12),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                ),
                                items: [
                                  const DropdownMenuItem<Patient?>(
                                    value: null,
                                    child: Text('Walk-in / Enter Name below'),
                                  ),
                                  ...patients.map((p) => DropdownMenuItem<Patient?>(
                                        value: p,
                                        child: Text('${p.name} (${p.email})'),
                                      )),
                                ],
                                onChanged: (p) =>
                                    setState(() => _selectedPatient = p),
                              ),
                            ),
                            if (_selectedPatient == null) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  key: const Key('walkInNameField'),
                                  controller: _walkInController,
                                  decoration: InputDecoration(
                                    labelText: 'Walk-in Patient Name',
                                    labelStyle: GoogleFonts.nunito(fontSize: 12),
                                    border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8)),
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 12),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Catalog Filter & Search
                      Row(
                        children: [
                          _buildFilterTab('All', 'All'),
                          const SizedBox(width: 6),
                          _buildFilterTab('Services', 'Services'),
                          const SizedBox(width: 6),
                          _buildFilterTab('Packages', 'Packages'),
                          const Spacer(),
                          Container(
                            width: 220,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AdminColors.cardBorder),
                            ),
                            child: TextField(
                              controller: _searchController,
                              style: GoogleFonts.nunito(fontSize: 12),
                              onChanged: (v) =>
                                  setState(() => _searchQuery = v),
                              decoration: InputDecoration(
                                hintText: 'Search catalog...',
                                hintStyle: GoogleFonts.nunito(
                                    color: AdminColors.textMuted, fontSize: 12),
                                prefixIcon: const Icon(Icons.search,
                                    size: 16, color: AdminColors.textMuted),
                                border: InputBorder.none,
                                contentPadding:
                                    const EdgeInsets.symmetric(vertical: 8),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Product Catalog Grid
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AdminColors.cardBorder),
                          ),
                          child: GridView.count(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 2.2,
                            children: [
                              ...filteredServices.map((s) => _buildCatalogItemCard(
                                    service: s,
                                  )),
                              ...filteredPackages.map((p) => _buildCatalogItemCard(
                                    package: p,
                                  )),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                // Right Column: Cart & Checkout
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AdminColors.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Current Order / Cart',
                                style: GoogleFonts.fredoka(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AdminColors.textPrimary)),
                            if (_cart.isNotEmpty)
                              TextButton(
                                onPressed: () => setState(() => _cart.clear()),
                                child: Text('Clear',
                                    style: GoogleFonts.nunito(
                                        fontSize: 12, color: Colors.red)),
                              ),
                          ],
                        ),
                        const Divider(height: 16),
                        Expanded(
                          child: _cart.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.shopping_cart_outlined,
                                          size: 40, color: AdminColors.textLight),
                                      const SizedBox(height: 8),
                                      Text('Cart is empty',
                                          style: GoogleFonts.nunito(
                                              fontSize: 13,
                                              color: AdminColors.textMuted)),
                                      Text('Select services or packages from the catalog',
                                          style: GoogleFonts.nunito(
                                              fontSize: 11,
                                              color: AdminColors.textLight)),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: _cart.length,
                                  itemBuilder: (context, index) {
                                    final item = _cart[index];
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(item.name,
                                                    style: GoogleFonts.nunito(
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w700,
                                                        color: AdminColors.textPrimary),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis),
                                                Text(
                                                    '${Formatters.currency(item.price)} each',
                                                    style: GoogleFonts.nunito(
                                                        fontSize: 10,
                                                        color: AdminColors.textMuted)),
                                              ],
                                            ),
                                          ),
                                          Row(
                                            children: [
                                              InkWell(
                                                onTap: () =>
                                                    _updateQuantity(index, -1),
                                                child: Container(
                                                  width: 24,
                                                  height: 24,
                                                  decoration: BoxDecoration(
                                                      color: AdminColors.pageBg,
                                                      borderRadius:
                                                          BorderRadius.circular(4)),
                                                  child: const Icon(Icons.remove,
                                                      size: 14),
                                                ),
                                              ),
                                              Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8),
                                                child: Text('${item.quantity}',
                                                    style: GoogleFonts.nunito(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700)),
                                              ),
                                              InkWell(
                                                onTap: () =>
                                                    _updateQuantity(index, 1),
                                                child: Container(
                                                  width: 24,
                                                  height: 24,
                                                  decoration: BoxDecoration(
                                                      color: AdminColors.pageBg,
                                                      borderRadius:
                                                          BorderRadius.circular(4)),
                                                  child: const Icon(Icons.add,
                                                      size: 14),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(width: 12),
                                          Text(Formatters.currency(item.total),
                                              style: GoogleFonts.nunito(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: AdminColors.primary)),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                        ),
                        const Divider(height: 16),
                        Row(
                          children: [
                            Text('Payment Method:',
                                style: GoogleFonts.nunito(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AdminColors.textPrimary)),
                            const Spacer(),
                            DropdownButton<String>(
                              value: _paymentMethod,
                              style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AdminColors.textPrimary),
                              items: ['Cash', 'GCash', 'PhilHealth', 'Credit Card']
                                  .map((m) =>
                                      DropdownMenuItem(value: m, child: Text(m)))
                                  .toList(),
                              onChanged: (m) =>
                                  setState(() => _paymentMethod = m ?? 'Cash'),
                            ),
                          ],
                        ),
                        if (_isCash) ...[
                          const SizedBox(height: 8),
                          TextField(
                            key: const Key('amountPaidField'),
                            controller: _amountPaidController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            style: GoogleFonts.nunito(fontSize: 12),
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: 'Amount Paid',
                              labelStyle: GoogleFonts.nunito(fontSize: 12),
                              hintText: '0.00',
                              hintStyle: GoogleFonts.nunito(
                                  fontSize: 11, color: AdminColors.textMuted),
                              isDense: true,
                              prefixText: '₱ ',
                              prefixStyle: GoogleFonts.nunito(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AdminColors.textPrimary),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8)),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Change:',
                                  style: GoogleFonts.nunito(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AdminColors.textSecondary)),
                              Text(
                                _changeAmount != null
                                    ? (_changeAmount! >= 0
                                        ? Formatters.currency(_changeAmount!)
                                        : '−${Formatters.currency(-_changeAmount!)}')
                                    : '₱0.00',
                                style: GoogleFonts.nunito(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: _changeAmount != null &&
                                            _changeAmount! < 0
                                        ? const Color(0xFFDC2626)
                                        : AdminColors.primary),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 8),
                        TextField(
                          key: const Key('referenceField'),
                          controller: _referenceController,
                          style: GoogleFonts.nunito(fontSize: 12),
                          decoration: InputDecoration(
                            labelText: 'Reference No. (optional)',
                            labelStyle: GoogleFonts.nunito(fontSize: 12),
                            hintText: 'GCash / OR / transfer ref #',
                            hintStyle: GoogleFonts.nunito(
                                fontSize: 11, color: AdminColors.textMuted),
                            isDense: true,
                            border:
                                OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Total Amount:',
                                style: GoogleFonts.fredoka(
                                    fontSize: 16, color: AdminColors.textPrimary)),
                            Text(Formatters.currency(_cartTotal),
                                style: GoogleFonts.fredoka(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: AdminColors.primary)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: ElevatedButton.icon(
                            onPressed: _cart.isEmpty || _saving
                                ? null
                                : _completeTransaction,
                            icon: const Icon(Icons.payment, size: 18),
                            label: Text(_saving
                                ? 'Saving…'
                                : 'Complete Transaction & Print Receipt'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AdminColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                              textStyle: GoogleFonts.nunito(
                                  fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTab(String label, String value) {
    final isActive = _productFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _productFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AdminColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: isActive ? AdminColors.primary : AdminColors.cardBorder),
        ),
        child: Text(label,
            style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : AdminColors.textMuted)),
      ),
    );
  }

  Widget _buildCatalogItemCard({
    ClinicService? service,
    MaternityPackage? package,
  }) {
    final isPackage = package != null;
    final pkg = package;
    final svc = service;
    final name = isPackage ? pkg!.name : svc!.name;
    final price = isPackage ? pkg!.price : svc!.price;
    final category = isPackage ? 'Maternity Package' : (svc!.category ?? 'Service');
    final id = isPackage ? pkg!.id : svc!.id;

    return InkWell(
      onTap: () => _addToCart(
          id: id, name: name, price: price, category: category, isPackage: isPackage),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AdminColors.pageBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AdminColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(name,
                      style: GoogleFonts.nunito(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AdminColors.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
                Badge(
                  label: isPackage ? 'Pkg' : 'Svc',
                  backgroundColor:
                      isPackage ? const Color(0xFFF3E8FF) : AdminColors.successBg,
                  foregroundColor:
                      isPackage ? const Color(0xFF9333EA) : AdminColors.success,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(category,
                      style: GoogleFonts.nunito(
                          fontSize: 10, color: AdminColors.textMuted)),
                ),
                Text(Formatters.currency(price),
                    style: GoogleFonts.fredoka(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.primary)),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => _showItemDetails(service: service, package: package),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AdminColors.border),
                    ),
                    child: const Icon(Icons.info_outline, size: 13, color: AdminColors.textMuted),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showItemDetails({ClinicService? service, MaternityPackage? package}) {
    final isPackage = package != null;
    final pkg = package;
    final svc = service;
    final name = isPackage ? pkg!.name : svc!.name;
    final price = isPackage ? pkg!.price : svc!.price;
    final category = isPackage ? 'Maternity Package' : (svc!.category ?? 'Service');
    final description = isPackage ? pkg!.description : svc!.description;

    MommoModal.show(
      context: context,
      title: name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isPackage ? const Color(0xFFF3E8FF) : AdminColors.successBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isPackage ? Icons.inventory_2 : Icons.medical_services,
                  color: isPackage ? const Color(0xFF9333EA) : AdminColors.success,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: GoogleFonts.nunito(
                            fontSize: 16, fontWeight: FontWeight.w700, color: AdminColors.textPrimary)),
                    Text(category,
                        style: GoogleFonts.nunito(fontSize: 13, color: AdminColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AdminColors.pageBg, borderRadius: BorderRadius.circular(12)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('PRICE',
                    style: GoogleFonts.nunito(
                        fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
                Text(Formatters.currency(price),
                    style: GoogleFonts.fredoka(
                        fontSize: 18, fontWeight: FontWeight.w700, color: AdminColors.primary)),
              ],
            ),
          ),
          if (isPackage && pkg!.serviceIds.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AdminColors.pageBg, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('INCLUDED SERVICES (${pkg.serviceIds.length})',
                      style: GoogleFonts.nunito(
                          fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
                  const SizedBox(height: 8),
                  Text(pkg.serviceIds.join(', '),
                      style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textSecondary)),
                ],
              ),
            ),
          ],
          if (description != null && description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AdminColors.pageBg, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DESCRIPTION',
                      style: GoogleFonts.nunito(
                          fontSize: 10, fontWeight: FontWeight.w600, color: AdminColors.textMuted, letterSpacing: 0.5)),
                  const SizedBox(height: 4),
                  Text(description,
                      style: GoogleFonts.nunito(fontSize: 12, color: AdminColors.textSecondary)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}