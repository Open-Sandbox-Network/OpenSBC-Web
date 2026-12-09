defmodule OpenSbcWeb.SandboxPolicyHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Policies.Domain.PolicyKind
  alias OpenSbcWeb.SandboxComponents

  embed_templates "sandbox_policy_html/*"

  @spec compare_path(String.t(), PolicyKind.t(), pos_integer(), pos_integer()) :: String.t()
  def compare_path(slug, kind, from, to),
    do: ~p"/sandboxes/#{slug}/policies/#{Atom.to_string(kind)}/compare?#{[from: from, to: to]}"

  @spec pairs([map()]) :: [{map(), map()}]
  def pairs(versions), do: Enum.zip(versions, Enum.drop(versions, 1))

  @spec status_text(map()) :: String.t()
  def status_text(%{source: nil}), do: "Not checked yet."
  def status_text(%{source: %{status: :pending}}), do: "Waiting for the next check."

  def status_text(%{source: %{status: :not_found}}),
    do:
      "No readable page was found. The site may block automated visits or build its pages with scripts."

  def status_text(%{source: %{status: :found}}), do: ""

  @spec line_count(non_neg_integer()) :: String.t()
  def line_count(1), do: "1 line"
  def line_count(count), do: "#{count} lines"

  @spec short_digest(String.t()) :: String.t()
  def short_digest(digest), do: binary_part(digest, 0, 12)

  @spec when_text(DateTime.t()) :: String.t()
  def when_text(at), do: Calendar.strftime(at, "%-d %b %Y, %H:%M UTC")
end
