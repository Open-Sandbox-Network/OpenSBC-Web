defmodule OpenSbc.Directory.Infrastructure.SlugReservation do
  @moduledoc false

  import Ecto.Query

  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.Records.Infrastructure.RecordEntryRecord
  alias OpenSbc.Repo

  @spec taken?(String.t()) :: boolean()
  def taken?(slug) do
    Repo.exists?(from s in SandboxRecord, where: s.slug == ^slug) or
      Repo.exists?(
        from e in RecordEntryRecord, where: is_nil(e.sandbox_id) and e.sandbox_slug == ^slug
      )
  end
end
