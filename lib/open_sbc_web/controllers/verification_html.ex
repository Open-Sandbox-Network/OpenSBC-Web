defmodule OpenSbcWeb.VerificationHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.ManageComponents

  alias OpenSbc.Verification.Domain.{Failure, Proof, Verification}

  embed_templates "verification_html/*"

  @spec error_lines(Verification.t() | nil) :: [String.t()]
  def error_lines(%Verification{status: status, last_error: error}) when status != :verified,
    do: Failure.lines(error)

  def error_lines(%Verification{status: :verified, failure_count: failures, last_error: error})
      when failures > 0,
      do: Failure.lines(error)

  def error_lines(_verification), do: []

  @spec method_name(Verification.method() | nil) :: String.t() | nil
  def method_name(:dns), do: "DNS record"
  def method_name(:file), do: "Verification file"
  def method_name(nil), do: nil
end
