defmodule OpenSbc.Support.Domain.TicketInputTest do
  use ExUnit.Case, async: true

  alias OpenSbc.Support.Domain.TicketInput

  test "tickets default to private and require explicit public selection" do
    assert {:ok, private} =
             TicketInput.ticket(%{"subject" => "Sign-in issue", "description" => "Sign-in fails"})

    refute private.public

    assert {:ok, public} =
             TicketInput.ticket(%{
               "subject" => "Sign-in issue",
               "description" => "Sign-in fails",
               "public" => "true"
             })

    assert public.public
  end

  test "ticket text is required and bounded" do
    assert {:error, {:invalid, errors}} =
             TicketInput.ticket(%{"subject" => "", "description" => ""})

    assert Keyword.has_key?(errors, :subject)
    assert Keyword.has_key?(errors, :description)
  end

  test "replies require text" do
    assert {:ok, "Thanks for your help."} =
             TicketInput.reply(%{"body" => " Thanks for your help. "})

    assert {:error, {:invalid, [body: _]}} = TicketInput.reply(nil)
  end
end
