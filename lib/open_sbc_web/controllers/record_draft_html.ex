defmodule OpenSbcWeb.RecordDraftHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Records.Domain.{Entry, EntryRules}

  embed_templates "record_draft_html/*"

  @spec kind_options() :: [{String.t(), String.t()}]
  def kind_options,
    do: Enum.map(EntryRules.writable_kinds(), &{Entry.label(&1), Atom.to_string(&1)})
end
