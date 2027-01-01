defmodule OpenSbc.Community.Application.ConfirmJobApplication do
  @moduledoc false

  alias OpenSbc.Community.Application.JobApplicationRepository

  def call(token) when is_binary(token) and byte_size(token) <= 128 do
    digest = :crypto.hash(:sha256, token) |> Base.encode16(case: :lower)
    JobApplicationRepository.impl().confirm(digest, DateTime.utc_now(:second))
  end

  def call(_token), do: {:error, :invalid}
end
