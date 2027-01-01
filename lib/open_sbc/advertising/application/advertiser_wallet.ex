defmodule OpenSbc.Advertising.Application.AdvertiserWallet do
  @moduledoc false

  alias OpenSbc.Advertising.Application.WalletRepository

  @microunits_per_cent 1_000
  @click_cost 10 * @microunits_per_cent
  @view_cost 100
  @milestone_spend 5_000 * @microunits_per_cent
  @milestone_credit @milestone_spend

  def balance(user_id), do: WalletRepository.impl().balance(user_id)

  def credit_topup(user_id, session_id, amount_cents)
      when is_integer(amount_cents) and amount_cents >= 500 and amount_cents <= 50_000 do
    WalletRepository.impl().credit_topup(user_id, session_id, amount_cents)
  end

  def credit_topup(_user_id, _session_id, _amount_cents), do: {:error, :invalid_amount}

  def record_click(campaign_id, visitor_hash, day, viewer_id) do
    WalletRepository.impl().record_usage(
      campaign_id,
      "click",
      visitor_hash,
      day,
      viewer_id,
      @click_cost,
      @milestone_spend,
      @milestone_credit
    )
  end

  def record_view(campaign_id, visitor_hash, day, viewer_id) do
    WalletRepository.impl().record_usage(
      campaign_id,
      "view",
      visitor_hash,
      day,
      viewer_id,
      @view_cost,
      @milestone_spend,
      @milestone_credit
    )
  end

  def cents_to_microunits(cents) when is_integer(cents), do: cents * @microunits_per_cent

  def prune_expired_events(cutoff),
    do: WalletRepository.impl().prune_expired_events(cutoff)
end
