defmodule OpenSbc.Protection.Application.VerifyHuman do
  @moduledoc false

  alias OpenSbc.Protection.Application.HumanCheck

  @spec call(String.t() | nil, String.t() | nil) :: :ok | {:error, :failed | :unavailable}
  def call(response_token, remote_ip), do: HumanCheck.impl().verify(response_token, remote_ip)
end
