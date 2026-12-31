defmodule OpenSbc.Records.Domain.Entry do
  @moduledoc false

  @kinds [
    :statement,
    :event,
    :transfer,
    :shutdown,
    :reopened,
    :correction,
    :policy_change,
    :deleted
  ]

  @enforce_keys [:sandbox_id, :sequence, :kind, :title, :recorded_at, :hash]
  defstruct [
    :id,
    :sandbox_id,
    :sandbox_slug,
    :sandbox_name,
    :sandbox_icon,
    :sequence,
    :kind,
    :title,
    :body,
    :occurred_on,
    :corrects_sequence,
    :recorded_at,
    :previous_hash,
    :hash,
    :signature,
    :key_id,
    signers: []
  ]

  @type kind ::
          :statement
          | :event
          | :transfer
          | :shutdown
          | :reopened
          | :correction
          | :policy_change
          | :deleted
  @type signer :: %{user_id: pos_integer(), username: String.t()}

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          sandbox_id: pos_integer() | nil,
          sandbox_slug: String.t(),
          sandbox_name: String.t(),
          sandbox_icon: String.t() | nil,
          sequence: pos_integer(),
          kind: kind(),
          title: String.t(),
          body: String.t() | nil,
          occurred_on: Date.t() | nil,
          corrects_sequence: pos_integer() | nil,
          recorded_at: DateTime.t(),
          previous_hash: String.t() | nil,
          hash: String.t(),
          signature: String.t() | nil,
          key_id: String.t() | nil,
          signers: [signer()]
        }

  @spec kinds() :: [kind()]
  def kinds, do: @kinds

  @spec kind_from_param(term()) :: kind() | nil
  def kind_from_param(param) when is_binary(param),
    do: Enum.find(@kinds, &(Atom.to_string(&1) == param))

  def kind_from_param(_param), do: nil

  @spec label(kind()) :: String.t()
  def label(:statement), do: "Statement"
  def label(:event), do: "Event"
  def label(:transfer), do: "Ownership transfer"
  def label(:shutdown), do: "Shutdown"
  def label(:reopened), do: "Reopened"
  def label(:correction), do: "Correction"
  def label(:policy_change), do: "Policy change"
  def label(:deleted), do: "Deleted"

  @spec description(kind()) :: String.t()
  def description(:statement),
    do: "A public statement signed by the people running the sandbox."

  def description(:event), do: "A notable moment in the sandbox's history."

  def description(:transfer),
    do: "Ownership of the sandbox passed to a different account."

  def description(:shutdown), do: "The sandbox was taken offline by its operators."
  def description(:reopened), do: "A shut-down sandbox was brought back online."
  def description(:correction), do: "Amends or corrects an earlier record in the chain."

  def description(:policy_change),
    do: "The sandbox's privacy policy or terms of service changed."

  def description(:deleted),
    do: "The sandbox and its listing were permanently deleted."

  @spec icon(kind()) :: String.t()
  def icon(:statement), do: "flag"
  def icon(:event), do: "star"
  def icon(:transfer), do: "users"
  def icon(:shutdown), do: "alert"
  def icon(:reopened), do: "check"
  def icon(:correction), do: "edit"
  def icon(:policy_change), do: "shield"
  def icon(:deleted), do: "trash"
end
