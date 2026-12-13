defmodule OpenSbc.Directory.Domain.Listings.ListingDeletion do
  @moduledoc false

  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Input.Domain.Text

  @reason_limit 2_000
  @entry_title "Listing deleted"

  @type input :: %{reason: String.t() | nil}

  @spec reason_limit() :: pos_integer()
  def reason_limit, do: @reason_limit

  @spec entry_title() :: String.t()
  def entry_title, do: @entry_title

  @spec authorize(SandboxSummary.t()) :: :ok | {:error, :forbidden}
  def authorize(%SandboxSummary{viewer_owns: true}), do: :ok
  def authorize(%SandboxSummary{}), do: {:error, :forbidden}

  @spec refusal(SandboxSummary.t(), open_transfer :: boolean()) :: String.t() | nil
  def refusal(%SandboxSummary{locked: true}, _open_transfer),
    do: "An administrator locked this sandbox. You cannot delete it now."

  def refusal(%SandboxSummary{owner: %{publishing_suspended: true}}, _open_transfer),
    do: "An administrator paused publishing, so you cannot delete this sandbox now."

  def refusal(%SandboxSummary{}, true),
    do: "Cancel the ownership transfer before you delete this sandbox."

  def refusal(%SandboxSummary{}, false), do: nil

  @spec validate(map(), String.t()) ::
          {:ok, input()} | {:error, {:invalid, [{atom(), String.t()}]}}
  def validate(params, sandbox_name) when is_map(params) do
    typed_name = Text.line(params["name"])
    raw_reason = Text.text(params["reason"])

    errors =
      [
        name: name_error(typed_name, Text.line(sandbox_name)),
        reason:
          if(Text.too_long?(raw_reason, @reason_limit),
            do: Text.too_long_message(@reason_limit)
          )
      ]
      |> Enum.reject(fn {_field, message} -> is_nil(message) end)

    if errors == [],
      do: {:ok, %{reason: Text.blank_to_nil(raw_reason)}},
      else: {:error, {:invalid, errors}}
  end

  defp name_error("", _sandbox_name), do: "Type the name of the sandbox to confirm."
  defp name_error(name, name), do: nil
  defp name_error(_typed_name, _sandbox_name), do: "That does not match the name of the sandbox."
end
