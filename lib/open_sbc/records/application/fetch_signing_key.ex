defmodule OpenSbc.Records.Application.FetchSigningKey do
  @moduledoc false

  alias OpenSbc.Records.Application.RecordSigner

  @spec call() :: RecordSigner.public_key()
  def call, do: RecordSigner.impl().public_key()
end
