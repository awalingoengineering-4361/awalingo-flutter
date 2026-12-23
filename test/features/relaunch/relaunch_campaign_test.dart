import 'package:flutter_test/flutter_test.dart';
import 'package:awalingo/features/relaunch/relaunch_campaign.dart';

void main() {
  test('reads the shared amount, deadline, and credited balance', () {
    final status = CampaignStatus.fromJson({
      'campaignCode': 'awaquiz-relaunch-2026',
      'state': 'CLAIMED',
      'rewardCowries': 20,
      'closesAt': '2027-01-05T23:00:00+01:00',
      'claimedAt': '2026-12-23T09:00:00Z',
      'cowryBalance': 74,
    });
    expect(status.state, CampaignState.claimed);
    expect(status.closesAt, DateTime.utc(2027, 1, 5, 22));
    expect(status.cowryBalance, 74);
  });
}
