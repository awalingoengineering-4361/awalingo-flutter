import 'package:supabase_flutter/supabase_flutter.dart';

const relaunchCampaignCode = 'awaquiz-relaunch-2026';

enum CampaignState { eligible, claimed, notStarted, closed, disabled }

class CampaignStatus {
  final CampaignState state;
  final DateTime? closesAt;
  final int cowryBalance;

  const CampaignStatus({
    required this.state,
    required this.closesAt,
    required this.cowryBalance,
  });

  factory CampaignStatus.fromJson(Map<String, dynamic> json) {
    if (json['campaignCode'] != relaunchCampaignCode ||
        json['rewardCowries'] != 20) {
      throw const FormatException('Unexpected relaunch campaign');
    }
    final state = switch (json['state']) {
      'ELIGIBLE' => CampaignState.eligible,
      'CLAIMED' => CampaignState.claimed,
      'NOT_STARTED' => CampaignState.notStarted,
      'CLOSED' => CampaignState.closed,
      'DISABLED' => CampaignState.disabled,
      _ => throw const FormatException('Invalid relaunch campaign state'),
    };
    final closesAt = json['closesAt'] as String?;
    return CampaignStatus(
      state: state,
      closesAt: closesAt == null ? null : DateTime.parse(closesAt),
      cowryBalance: json['cowryBalance'] as int,
    );
  }
}

class RelaunchRepository {
  final SupabaseClient client;

  const RelaunchRepository(this.client);

  Future<CampaignStatus> readStatus() async {
    final result = await client.rpc(
      'get_relaunch_campaign_status',
      params: const {},
      get: true,
    );
    return CampaignStatus.fromJson(result as Map<String, dynamic>);
  }

  Future<({CampaignStatus status, bool awarded})> claim() async {
    final result =
        await client.rpc(
              'claim_relaunch_campaign',
              params: {'p_source': 'FLUTTER'},
            )
            as Map<String, dynamic>;
    final outcome = result['outcome'];
    if (outcome != 'CLAIMED' && outcome != 'ALREADY_CLAIMED') {
      throw const FormatException('Invalid relaunch claim outcome');
    }
    return (
      status: CampaignStatus.fromJson(
        result['campaign'] as Map<String, dynamic>,
      ),
      awarded: outcome == 'CLAIMED',
    );
  }
}
