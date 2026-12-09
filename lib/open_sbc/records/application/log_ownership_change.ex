defmodule OpenSbc.Records.Application.LogOwnershipChange do
  @moduledoc false

  alias OpenSbc.Records.Application.{AppendEntry, TransferRepository}

  @type change :: {:assigned, String.t()} | {:claim_approved, pos_integer()} | :removed

  @spec call(pos_integer(), change(), pos_integer(), DateTime.t()) :: :ok
  def call(sandbox_id, change, actor_id, %DateTime{} = now) do
    names =
      TransferRepository.impl().usernames(Enum.reject([actor_id, subject_id(change)], &is_nil/1))

    actor = Map.get(names, actor_id, "staff")

    {:ok, _entry} =
      AppendEntry.call(
        sandbox_id,
        %{
          kind: :transfer,
          title: title(change, actor, names),
          body: nil,
          occurred_on: nil,
          corrects_sequence: nil,
          signers: [%{user_id: actor_id, username: actor}]
        },
        now
      )

    :ok
  end

  defp subject_id({:claim_approved, user_id}), do: user_id
  defp subject_id(_change), do: nil

  defp title({:assigned, username}, actor, _names),
    do: "@#{actor} assigned ownership to @#{username}"

  defp title(:removed, actor, _names), do: "@#{actor} removed the owner"

  defp title({:claim_approved, user_id}, actor, names),
    do: "@#{actor} approved the ownership claim of @#{Map.get(names, user_id, "a member")}"
end
