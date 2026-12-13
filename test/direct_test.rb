require "test_helper"

class Something
  include Direct

  def initialize(save: true)
    @save = save
  end
  attr_reader :save

  def save!
    if save
      as_directed(:success)
    else
      as_directed(:failure, "oops!")
    end
  end

  def unknown
    as_directed(:missing_procedure)
  end
end

class PassThrough
  include Direct.allow_missing_directions

  def save
    as_directed(:success)
    "it worked!"
  end

  def other
    as_directed(:specialized)
    as_directed(:other)
  end
end

class DirectTest < Minitest::Test
  def do_it(save: true)
    Something.new(save: save).direct(:success) { |something|
      @result = "it worked! #{something}"
    }.direct(:failure) { |something, errors|
      @result = "it failed! #{errors}"
    }.save!
    @result
  end

  def test_that_it_runs_success_path
    assert_match(/it worked!.*Something/, do_it(save: true))
  end

  def test_that_it_runs_failure_path
    assert_equal("it failed! oops!", do_it(save: false))
  end

  def test_that_it_passes_the_object_to_the_path
    object = Something.new.direct(:success) { |passed_object|
      passed_object
    }
    assert_equal [object], object.save!
  end

  def test_that_it_runs_multiple_blocks
    @results = []
    Something.new
      .direct(:failure) { |_| @results << "nope" }
      .direct(:success) { |_| @results << "first" }
      .direct(:success) { |_| @results << "second" }
      .save!

    assert_equal ["first", "second"], @results
  end

  def test_that_it_runs_multiple_alternate_blocks
    @results = []
    Something.new(save: false)
      .direct(:success) { |_| @results << "nope" }
      .direct(:failure) { |_| @results << "first" }
      .direct(:failure) { |_| @results << "second" }
      .save!

    assert_equal ["first", "second"], @results
  end

  def test_that_it_raises_error_for_unknown_direction
    err = assert_raises(Direct::MissingProcedure) do
      Something.new.unknown
    end
    assert_match(/Procedure for :missing_procedure was reached but not specified./, err.message)
  end

  def test_that_it_allows_no_directions
    assert_equal "it worked!", PassThrough.new.save
  end

  def test_that_it_executes_provided_directions
    object = PassThrough.new.direct(:other) { "it worked!" }
    assert_equal ["it worked!"], object.other
  end
end

class Announcer
  include Direct

  def announce(key, ...)
    as_directed(key, ...)
  end
end

class MultipleKeysTest < Minitest::Test
  def test_that_it_uses_a_callable_for_every_key
    object = Announcer.new.direct(:this, :that, ->(_) { "called!" })

    assert_equal ["called!"], object.announce(:this)
    assert_equal ["called!"], object.announce(:that)
  end

  def test_that_it_uses_a_block_for_every_key
    object = Announcer.new.direct(:this, :that) { "called!" }

    assert_equal ["called!"], object.announce(:this)
    assert_equal ["called!"], object.announce(:that)
  end

  def test_that_when_accepts_multiple_keys
    object = Announcer.new.when(:this, :that, ->(_) { "called!" })

    assert_equal ["called!"], object.announce(:this)
    assert_equal ["called!"], object.announce(:that)
  end

  def test_that_it_adds_to_blocks_already_given_for_a_key
    object = Announcer.new
      .direct(:this) { "first" }
      .direct(:this, :that) { "second" }

    assert_equal ["first", "second"], object.announce(:this)
    assert_equal ["second"], object.announce(:that)
  end

  def test_that_it_requires_a_callable_or_block
    err = assert_raises(ArgumentError) { Announcer.new.direct(:this, :that) }

    assert_equal "No callable or block was given for :this, :that.", err.message
  end

  def test_that_it_requires_a_callable_or_block_for_a_single_key
    err = assert_raises(ArgumentError) { Announcer.new.direct(:this) }

    assert_equal "No callable or block was given for :this.", err.message
  end

  def test_that_it_uses_the_block_when_the_callable_is_nil
    object = Announcer.new.direct(:this, nil) { "from the block" }

    assert_equal ["from the block"], object.announce(:this)
    assert_raises(Direct::MissingProcedure) { object.announce(nil) }
  end

  def test_that_it_prefers_the_callable_over_the_block
    object = Announcer.new.direct(:this, ->(_) { "from the callable" }) { "from the block" }

    assert_equal ["from the callable"], object.announce(:this)
  end

  def test_that_it_treats_an_array_as_a_single_key
    object = Announcer.new.direct([:this, :that]) { "called!" }

    assert_equal ["called!"], object.announce([:this, :that])
    assert_raises(Direct::MissingProcedure) { object.announce(:this) }
  end
end

class DirectionKeywordTest < Minitest::Test
  class Reporter
    def call(_object, *data, direction:)
      [direction, data]
    end

    def report(_object, direction:)
      direction
    end
  end

  # An object whose own "method" hides Object#method
  class Request
    def call(_object)
      "requested!"
    end

    def method
      "GET"
    end
  end

  # An object which answers "call" without defining it
  class Proxy
    def method_missing(name, *)
      (name == :call) ? "proxied!" : super
    end

    def respond_to_missing?(name, include_all = false)
      name == :call || super
    end
  end

  def test_that_a_block_receives_the_direction_it_was_run_for
    object = Announcer.new.direct(:this, :that) { |_, direction:| direction }

    assert_equal [:this], object.announce(:this)
    assert_equal [:that], object.announce(:that)
  end

  def test_that_a_block_receives_an_optional_direction
    object = Announcer.new.direct(:this) { |_, direction: :unknown| direction }

    assert_equal [:this], object.announce(:this)
  end

  def test_that_a_lambda_receives_the_direction_with_other_arguments
    callable = ->(_, message, level:, direction:) { [message, level, direction] }
    object = Announcer.new.direct(:this, callable)

    assert_equal [["hello", :info, :this]], object.announce(:this, "hello", level: :info)
  end

  def test_that_a_callable_object_receives_the_direction
    object = Announcer.new.direct(:this, :that, Reporter.new)

    assert_equal [[:that, ["data"]]], object.announce(:that, "data")
  end

  def test_that_a_method_object_receives_the_direction
    object = Announcer.new.direct(:this, Reporter.new.method(:report))

    assert_equal [:this], object.announce(:this)
  end

  def test_that_a_direction_given_to_as_directed_is_kept
    object = Announcer.new.direct(:this) { |_, direction:| direction }

    assert_equal [:north], object.announce(:this, direction: :north)
  end

  def test_that_a_direction_given_to_as_directed_is_collected
    object = Announcer.new.direct(:this) { |_, **options| options }

    assert_equal [{direction: :north}], object.announce(:this, direction: :north)
  end

  def test_that_collected_arguments_do_not_include_the_direction
    object = Announcer.new.direct(:this) { |_, *data, **options| [data, options] }

    assert_equal [[["data"], {level: :info}]], object.announce(:this, "data", level: :info)
  end

  def test_that_a_block_collecting_only_data_does_not_include_the_direction
    object = Announcer.new.direct(:this) { |_, *data| data }

    assert_equal [["data"]], object.announce(:this, "data")
  end

  def test_that_it_runs_a_callable_which_overrides_method
    object = Announcer.new.direct(:this, Request.new)

    assert_equal ["requested!"], object.announce(:this)
  end

  def test_that_it_runs_a_callable_which_does_not_define_call
    object = Announcer.new.direct(:this, Proxy.new)

    assert_equal ["proxied!"], object.announce(:this)
  end
end
