defmodule OpenSbc.Mail.Domain.Message do
  @moduledoc false

  @enforce_keys [:to, :subject, :text]
  defstruct [:to, :subject, :text]

  @type t :: %__MODULE__{to: String.t(), subject: String.t(), text: String.t()}
end
