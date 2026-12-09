defmodule OpenSbc.Protection.Infrastructure.TurnstileCheck do
  @moduledoc false

  @behaviour OpenSbc.Protection.Application.HumanCheck

  require Logger

  @endpoint "https://challenges.cloudflare.com/turnstile/v0/siteverify"
  @max_token_bytes 2048

  @impl true
  def verify(token, _remote_ip) when token in [nil, ""], do: {:error, :failed}
  def verify(token, _remote_ip) when not is_binary(token), do: {:error, :failed}
  def verify(token, _remote_ip) when byte_size(token) > @max_token_bytes, do: {:error, :failed}

  def verify(token, remote_ip) do
    form =
      [secret: secret_key(), response: token] ++
        if(remote_ip, do: [remoteip: remote_ip], else: [])

    case Req.post(@endpoint, form: form, receive_timeout: 5_000, retry: false) do
      {:ok, %Req.Response{status: 200, body: %{"success" => true} = body}} ->
        if allowed_hostname?(body["hostname"]), do: :ok, else: {:error, :failed}

      {:ok, %Req.Response{status: 200}} ->
        {:error, :failed}

      {:ok, %Req.Response{status: status}} ->
        Logger.warning("Turnstile verification returned HTTP #{status}")
        {:error, :unavailable}

      {:error, exception} ->
        Logger.warning("Turnstile verification failed: #{Exception.message(exception)}")
        {:error, :unavailable}
    end
  end

  defp secret_key,
    do: Application.fetch_env!(:open_sbc, :turnstile) |> Keyword.fetch!(:secret_key)

  defp allowed_hostname?(hostname) do
    case Application.fetch_env!(:open_sbc, :turnstile) |> Keyword.get(:hostnames) do
      nil -> true
      hostnames -> hostname in hostnames
    end
  end
end
