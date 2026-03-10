import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/subscription.dart';
import '../services/database_helper.dart';
import '../repositories/subscription_repository.dart';

final subscriptionRepository = SubscriptionRepository();

final subscriptionProvider =
    AsyncNotifierProvider<SubscriptionNotifier, List<Subscription>>(
        SubscriptionNotifier.new);

class SubscriptionNotifier extends AsyncNotifier<List<Subscription>> {
  @override
  Future<List<Subscription>> build() async {
    final sub = DatabaseHelper.instance.syncUpdateStream.listen((_) {
      ref.invalidateSelf();
    });
    ref.onDispose(() => sub.cancel());

    return subscriptionRepository.getAllSubscriptions();
  }

  Future<void> addSubscription(Subscription subscription) async {
    await subscriptionRepository.insertSubscription(subscription);
    ref.invalidateSelf();
  }

  Future<void> updateSubscription(Subscription subscription) async {
    await subscriptionRepository.updateSubscription(subscription);
    ref.invalidateSelf();
  }

  Future<void> deleteSubscription(String id) async {
    await subscriptionRepository.deleteSubscription(id);
    ref.invalidateSelf();
  }
}
