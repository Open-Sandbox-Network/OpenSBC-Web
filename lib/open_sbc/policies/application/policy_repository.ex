defmodule OpenSbc.Policies.Application.PolicyRepository do
  @moduledoc false

  alias OpenSbc.Policies.Domain.{PolicyKind, PolicySource, PolicyVersion}

  @type site :: %{sandbox_id: pos_integer(), slug: String.t(), website_url: String.t()}
  @type version_summary :: %{
          id: pos_integer(),
          digest: String.t(),
          url: String.t(),
          captured_at: DateTime.t()
        }

  @callback sites_to_scan() :: [site()]
  @callback sandbox_by_slug(String.t()) ::
              %{id: pos_integer(), slug: String.t(), name: String.t()} | nil
  @callback sources(pos_integer()) :: [PolicySource.t()]
  @callback source(pos_integer(), PolicyKind.t()) :: PolicySource.t() | nil
  @callback save_source(PolicySource.t()) :: PolicySource.t()
  @callback latest_version(pos_integer()) :: PolicyVersion.t() | nil
  @callback add_version(PolicyVersion.t()) :: PolicyVersion.t()
  @callback versions(pos_integer()) :: [version_summary()]
  @callback version(pos_integer()) :: PolicyVersion.t() | nil

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
