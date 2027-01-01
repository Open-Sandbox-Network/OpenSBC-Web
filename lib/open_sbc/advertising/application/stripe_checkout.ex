defmodule OpenSbc.Advertising.Application.StripeCheckout do
  @moduledoc false

  alias OpenSbc.Advertising.Application.AdvertiserWallet

  @endpoint "https://api.stripe.com/v1/checkout/sessions"
  @request_options [receive_timeout: 10_000, retry: false, redirect: false]

  def billing_enabled? do
    OpenSbc.FeatureFlags.Application.FeatureFlags.enabled?("advertising_billing")
  end

  def available? do
    configured?() and billing_enabled?()
  end

  def configured? do
    case Application.get_env(:open_sbc, :stripe, []) do
      settings when is_list(settings) ->
        is_binary(settings[:secret_key]) and settings[:secret_key] != "" and
          is_binary(settings[:webhook_secret]) and settings[:webhook_secret] != ""

      _settings ->
        false
    end
  end

  def create_topup(user_id, slug, amount_cents, success_url, cancel_url)
      when is_integer(user_id) and user_id > 0 and is_integer(amount_cents) and
             amount_cents >= 500 and amount_cents <= 50_000 do
    with true <- available?() || {:error, :not_configured},
         {:ok, session_url} <-
           stripe_checkout(user_id, slug, amount_cents, success_url, cancel_url) do
      {:ok, session_url}
    else
      {:error, reason} -> {:error, reason}
      false -> {:error, :not_configured}
    end
  end

  def create_topup(_user_id, _slug, _amount_cents, _success_url, _cancel_url),
    do: {:error, :invalid_amount}

  def handle_webhook(payload, signature) when is_binary(payload) and is_binary(signature) do
    with {:ok, settings} <- stripe_settings(),
         :ok <- verify_signature(payload, signature, settings[:webhook_secret]),
         {:ok, event} <- Jason.decode(payload) do
      case event do
        %{
          "type" => "checkout.session.completed",
          "data" => %{"object" => session}
        } ->
          apply_checkout(session)

        _other ->
          :ok
      end
    end
  end

  def handle_webhook(_payload, _signature), do: {:error, :invalid_signature}

  defp stripe_checkout(user_id, slug, amount_cents, success_url, cancel_url) do
    settings = Application.fetch_env!(:open_sbc, :stripe)

    form = [
      {"mode", "payment"},
      {"success_url", success_url},
      {"cancel_url", cancel_url},
      {"client_reference_id", Integer.to_string(user_id)},
      {"line_items[0][quantity]", "1"},
      {"line_items[0][price_data][currency]", "usd"},
      {"line_items[0][price_data][unit_amount]", Integer.to_string(amount_cents)},
      {"line_items[0][price_data][product_data][name]", "OpenSBC advertising credits"},
      {"metadata[user_id]", Integer.to_string(user_id)},
      {"metadata[sandbox_slug]", slug},
      {"metadata[amount_cents]", Integer.to_string(amount_cents)},
      {"payment_method_types[0]", "card"}
    ]

    case Req.post(
           @endpoint,
           [
             auth: {:bearer, settings[:secret_key]},
             form: form
           ] ++ @request_options
         ) do
      {:ok, %Req.Response{status: 200, body: %{"url" => url}}} when is_binary(url) ->
        case URI.parse(url) do
          %URI{scheme: "https", host: "checkout.stripe.com"} -> {:ok, url}
          _other -> {:error, :invalid_checkout_url}
        end

      {:ok, %Req.Response{}} ->
        {:error, :stripe_rejected}

      {:error, _exception} ->
        {:error, :stripe_unreachable}
    end
  end

  defp apply_checkout(session) do
    with true <- session["mode"] == "payment",
         true <- session["payment_status"] == "paid",
         true <- session["currency"] == "usd",
         session_id when is_binary(session_id) <- session["id"],
         client_user_id when is_binary(client_user_id) <- session["client_reference_id"],
         %{"user_id" => metadata_user_id, "amount_cents" => metadata_amount} <-
           session["metadata"],
         {:ok, user_id} <- positive_integer(metadata_user_id),
         {:ok, client_user_id} <- positive_integer(client_user_id),
         true <- user_id == client_user_id,
         {:ok, amount_cents} <- positive_integer(session["amount_total"]),
         {:ok, expected_cents} <- positive_integer(metadata_amount),
         true <- amount_cents == expected_cents,
         :ok <- AdvertiserWallet.credit_topup(user_id, session_id, amount_cents) do
      :ok
    else
      false -> {:error, :invalid_checkout}
      {:error, reason} -> {:error, reason}
      _other -> {:error, :invalid_checkout}
    end
  end

  defp positive_integer(value) when is_integer(value) and value > 0, do: {:ok, value}

  defp positive_integer(value) when is_binary(value) do
    case Integer.parse(value) do
      {integer, ""} when integer > 0 -> {:ok, integer}
      _other -> {:error, :invalid_checkout}
    end
  end

  defp positive_integer(_value), do: {:error, :invalid_checkout}

  defp stripe_settings do
    case Application.get_env(:open_sbc, :stripe, []) do
      settings when is_list(settings) ->
        if configured?(), do: {:ok, settings}, else: {:error, :not_configured}

      _settings ->
        {:error, :not_configured}
    end
  end

  defp verify_signature(payload, signature, secret) do
    parts = String.split(signature, ",")
    timestamp = Enum.find_value(parts, &value_for(&1, "t"))
    signatures = parts |> Enum.map(&value_for(&1, "v1")) |> Enum.reject(&is_nil/1)

    with {unix_time, ""} <- Integer.parse(timestamp || ""),
         true <- abs(System.system_time(:second) - unix_time) <= 300,
         expected <-
           :crypto.mac(:hmac, :sha256, secret, Integer.to_string(unix_time) <> "." <> payload)
           |> Base.encode16(case: :lower),
         true <- Enum.any?(signatures, &Plug.Crypto.secure_compare(expected, &1)) do
      :ok
    else
      _other -> {:error, :invalid_signature}
    end
  end

  defp value_for(part, key) do
    case String.split(part, "=", parts: 2) do
      [^key, value] -> value
      _other -> nil
    end
  end
end
