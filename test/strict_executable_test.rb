require "test_helper"

class Later
  def perform(callable)
    Direct.strict_defer {
      callable.call
    }
  end

  def do_more(callable)
    Direct.strict_defer(callable, "one", "two", this: "this", that: "that")
  end
end

class StrictExecutableTest < Minitest::Test
  def perform(&block)
    Later.new
      .perform(block)
      .success { "succeeded!" }
      .failure { "failed!" }
      .exception(NoMethodError) { "oops! no method!" }
      .value
  end

  def test_that_it_runs_success_path
    assert_equal(["succeeded!"], perform { true })
  end

  def test_that_it_runs_failure_path
    assert_equal(["failed!"], perform { false })
  end

  def test_that_it_runs_exception_path
    assert_equal(["oops! no method!"], perform { Object.no_method })
  end

  def test_that_it_runs_failure_with_no_exception_block
    deferred = Later.new
      .perform(-> { raise StandardError })
      .success { "this should not happen" }
      .failure { "failure block as expected!" }

    assert_equal(["failure block as expected!"], deferred.value)
  end

  def test_that_it_allows_additional_keys
    deferred = Later.new.perform(-> { "it works!" })
    deferred.direct(:alternate) { "the alternate works!" }
    assert_equal(["the alternate works!"], deferred.as_directed(:alternate))
  end

  def test_that_it_passes_exception_object_to_exception_block
    deferred = Later.new
      .perform(-> { raise StandardError, "oopsie!" })
      .exception { |obj, exception| exception.message }

    assert_equal(["oopsie!"], deferred.value)
  end

  def test_that_it_passes_additional_args
    deferred = Later.new
      .do_more(-> { true })
      .success { |deferred, result, object, *args, **kwargs| {args: args, kwargs: kwargs} }

    assert_equal([{args: ["one", "two"], kwargs: {this: "this", that: "that"}}], deferred.value)
  end

  def test_that_it_passes_additional_args_to_an_inherited_exception_block
    deferred = Later.new
      .do_more(-> { raise ArgumentError, "oopsie!" })
      .exception(StandardError) { |deferred, exception, object, *args, **kwargs| [exception.message, args, kwargs] }

    assert_equal([["oopsie!", ["one", "two"], {this: "this", that: "that"}]], deferred.value)
  end
end
