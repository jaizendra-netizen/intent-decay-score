defmodule IntentDecayScoreTest do
  use ExUnit.Case

  @csv "account,signal,weight,age_days\nAcme,pricing_page,10,0\nAcme,job_post,20,14\nGlobex,funding,30,28\nGlobex,pricing_page,10,1\n"

  test "a signal one half-life old counts half" do
    assert IntentDecayScore.decayed(20, 14, 14) == 10.0
  end

  test "age 0 keeps the full weight and two half-lives a quarter" do
    assert IntentDecayScore.decayed(8, 0, 7) == 8.0
    assert IntentDecayScore.decayed(8, 14, 7) == 2.0
  end

  test "scores sum the decayed signals and sort highest first" do
    {:ok, signals} = IntentDecayScore.parse_csv(@csv)
    [first, second] = IntentDecayScore.score(signals, 14)
    assert first.account == "Acme"
    assert_in_delta first.score, 20.0, 1.0e-9
    assert second.account == "Globex"
    assert_in_delta second.score, 7.5 + 10 * :math.pow(0.5, 1 / 14), 1.0e-9
  end

  test "newest signal age and count" do
    {:ok, signals} = IntentDecayScore.parse_csv(@csv)
    acme = signals |> IntentDecayScore.score(14) |> Enum.find(&(&1.account == "Acme"))
    assert acme.signals == 2 and acme.newest_days == 0.0
  end

  test "bad numbers and missing columns are errors" do
    assert {:error, _} = IntentDecayScore.parse_csv("account,signal,weight,age_days\nA,x,lots,1\n")
    assert {:error, _} = IntentDecayScore.parse_csv("account,signal,weight,age_days\nA,x,1,-2\n")
    assert {:error, _} = IntentDecayScore.parse_csv("account,weight\nA,1\n")
    assert {:error, "empty file"} = IntentDecayScore.parse_csv("")
  end

  test "format has a header and one line per account" do
    {:ok, signals} = IntentDecayScore.parse_csv(@csv)
    lines = signals |> IntentDecayScore.score(14) |> IntentDecayScore.format() |> String.split("\n", trim: true)
    assert length(lines) == 3
  end
end
