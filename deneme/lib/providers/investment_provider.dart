import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/investment.dart';
import '../services/database_helper.dart';
import '../repositories/investment_repository.dart';
import '../services/price_service.dart';

final investmentRepository = InvestmentRepository();

// Represents the state of investments including live prices
class InvestmentState {
  final List<Investment> investments;
  final Map<String, double> livePrices;

  InvestmentState({
    required this.investments,
    required this.livePrices,
  });

  InvestmentState copyWith({
    List<Investment>? investments,
    Map<String, double>? livePrices,
  }) {
    return InvestmentState(
      investments: investments ?? this.investments,
      livePrices: livePrices ?? this.livePrices,
    );
  }

  // Helper to get total portfolio value
  double get totalPortfolioValue {
    double total = 0;
    for (var inv in investments) {
      final currentPrice = livePrices[inv.name] ?? inv.averageCost;
      total += (currentPrice * inv.amount);
    }
    return total;
  }
}

final investmentProvider =
    AsyncNotifierProvider<InvestmentNotifier, InvestmentState>(
        InvestmentNotifier.new);

class InvestmentNotifier extends AsyncNotifier<InvestmentState> {
  final PriceService _priceService = PriceService();

  @override
  Future<InvestmentState> build() async {
    final sub = DatabaseHelper.instance.syncUpdateStream.listen((_) {
      ref.invalidateSelf();
    });
    ref.onDispose(() => sub.cancel());

    final investments = await investmentRepository.getAllInvestments();

    // Fetch live prices for these investments
    Map<String, double> prices = {};
    for (var inv in investments) {
      final price = await _priceService.getLivePrice(inv.symbol);
      if (price > 0) {
        prices[inv.name] = price;
      }
    }

    return InvestmentState(investments: investments, livePrices: prices);
  }

  Future<void> addInvestment(Investment investment) async {
    await investmentRepository.insertInvestment(investment);
    ref.invalidateSelf();
  }

  Future<void> updateInvestment(Investment investment) async {
    await investmentRepository.updateInvestment(investment);
    ref.invalidateSelf();
  }

  Future<void> deleteInvestment(String id) async {
    await investmentRepository.deleteInvestment(id);
    ref.invalidateSelf();
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }
}
