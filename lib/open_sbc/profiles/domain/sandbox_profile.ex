defmodule OpenSbc.Profiles.Domain.SandboxProfile do
  @moduledoc false

  alias OpenSbc.Profiles.Domain.FormText

  @username_max 64
  @profile_url_max 2048

  @enforce_keys [:sandbox_id]
  defstruct [:sandbox_id, :sandbox_username, :profile_url, favourite: false]

  @type t :: %__MODULE__{
          sandbox_id: pos_integer(),
          favourite: boolean(),
          sandbox_username: String.t() | nil,
          profile_url: String.t() | nil
        }

  @type form :: %{favourite: boolean(), username: term(), url: term()}
  @type change :: {:put, t()} | {:delete, pos_integer()}

  @spec username_max() :: pos_integer()
  def username_max, do: @username_max

  @spec profile_url_max() :: pos_integer()
  def profile_url_max, do: @profile_url_max

  @spec from_form(pos_integer(), String.t(), form()) :: {:ok, t() | nil} | {:error, [String.t()]}
  def from_form(sandbox_id, sandbox_name, form) do
    username =
      FormText.check(form.username, :line,
        max: @username_max,
        label: "your username on #{sandbox_name}"
      )

    profile_url = profile_url(form.url, sandbox_name)

    case {username, profile_url} do
      {{:ok, username}, {:ok, profile_url}} ->
        {:ok,
         build(sandbox_id, form.favourite == true, FormText.blank_to_nil(username), profile_url)}

      _invalid ->
        {:error, for({:error, message} <- [username, profile_url], do: message)}
    end
  end

  @spec change(t() | nil, t() | nil, pos_integer()) :: change() | :none
  def change(nil, nil, _sandbox_id), do: :none
  def change(_existing, nil, sandbox_id), do: {:delete, sandbox_id}
  def change(same, same, _sandbox_id), do: :none
  def change(_existing, %__MODULE__{} = wanted, _sandbox_id), do: {:put, wanted}

  defp build(_sandbox_id, false, nil, nil), do: nil

  defp build(sandbox_id, favourite, username, profile_url) do
    %__MODULE__{
      sandbox_id: sandbox_id,
      favourite: favourite,
      sandbox_username: username,
      profile_url: profile_url
    }
  end

  defp profile_url(value, sandbox_name) do
    text = if is_binary(value), do: String.trim(value), else: ""

    if text == "" do
      {:ok, nil}
    else
      case web_address(text) do
        {:ok, address} ->
          {:ok, address}

        :error ->
          {:error,
           "Enter a full web address starting with https:// for your profile on #{sandbox_name}."}
      end
    end
  end

  defp web_address(text) do
    with true <- String.length(text) <= @profile_url_max,
         {:ok, %URI{scheme: scheme, host: host} = uri}
         when scheme in ["http", "https"] and is_binary(host) and host != "" <- URI.new(text),
         address = URI.to_string(uri),
         true <- String.length(address) <= @profile_url_max do
      {:ok, address}
    else
      _failure -> :error
    end
  end
end
