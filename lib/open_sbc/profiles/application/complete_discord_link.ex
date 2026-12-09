defmodule OpenSbc.Profiles.Application.CompleteDiscordLink do
  @moduledoc false

  alias OpenSbc.Accounts.Application.RecordAuthEvent
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Profiles.Application.{DiscordLinkRepository, DiscordOAuth}
  alias OpenSbc.Profiles.Domain.{DiscordIdentity, DiscordLinkAttempt}

  @max_parameter_bytes 512

  @type request :: %{
          attempt: DiscordLinkAttempt.t() | nil,
          code: term(),
          state: term(),
          error: term(),
          credentials: DiscordOAuth.credentials() | nil,
          redirect_uri: String.t(),
          ip: String.t(),
          user_agent: String.t() | nil
        }

  @type error ::
          :not_configured
          | :cancelled
          | :missing_code
          | :expired_attempt
          | :code_rejected
          | :profile_unreadable
          | :unexpected_profile
          | :unreachable
          | :taken

  @spec call(Viewer.t(), request()) :: {:ok, DiscordIdentity.t()} | {:error, error()}
  def call(%Viewer{} = viewer, request) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    with {:ok, credentials} <- configured(Map.get(request, :credentials)),
         :ok <- not_cancelled(Map.get(request, :error)),
         {:ok, code, state} <- parameters(Map.get(request, :code), Map.get(request, :state)),
         :ok <- check_attempt(viewer, request, state, now),
         {:ok, access_token} <- exchange(code, request.redirect_uri, credentials),
         {:ok, identity} <- identity(access_token),
         :ok <- link(viewer, identity, now) do
      record(viewer, request, :success, nil)
      {:ok, identity}
    end
  end

  defp configured(%{client_id: _id, client_secret: _secret} = credentials), do: {:ok, credentials}
  defp configured(_credentials), do: {:error, :not_configured}

  defp not_cancelled(error) when is_binary(error) and error != "", do: {:error, :cancelled}
  defp not_cancelled(_error), do: :ok

  defp parameters(code, state) do
    if present?(code) and present?(state),
      do: {:ok, code, state},
      else: {:error, :missing_code}
  end

  defp present?(value),
    do: is_binary(value) and value != "" and byte_size(value) <= @max_parameter_bytes

  defp check_attempt(viewer, request, state, now) do
    if DiscordLinkAttempt.accepts?(Map.get(request, :attempt), state, viewer.id, now) do
      :ok
    else
      record(viewer, request, :failure, "bad-state")
      {:error, :expired_attempt}
    end
  end

  defp exchange(code, redirect_uri, credentials) do
    case DiscordOAuth.impl().exchange_code(code, redirect_uri, credentials) do
      {:ok, access_token} -> {:ok, access_token}
      {:error, :rejected} -> {:error, :code_rejected}
      {:error, :unreachable} -> {:error, :unreachable}
    end
  end

  defp identity(access_token) do
    case DiscordOAuth.impl().fetch_identity(access_token) do
      {:ok, profile} -> DiscordIdentity.from_profile(profile)
      {:error, :unreadable} -> {:error, :profile_unreadable}
      {:error, :unreachable} -> {:error, :unreachable}
    end
  end

  defp link(viewer, identity, now) do
    case DiscordLinkRepository.impl().link(viewer.id, identity, now) do
      :ok -> :ok
      {:error, :taken} -> {:error, :taken}
    end
  end

  defp record(viewer, request, outcome, reason) do
    RecordAuthEvent.call(
      "discord-link",
      outcome,
      %{ip: Map.get(request, :ip), user_agent: Map.get(request, :user_agent)},
      user_id: viewer.id,
      username: viewer.username,
      reason: reason
    )
  end
end
