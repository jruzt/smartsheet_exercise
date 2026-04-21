# frozen_string_literal: true

require "pathname"
require "yaml"

class AppConfig
  attr_reader :root, :raw

  def initialize(root:)
    @root = Pathname.new(root)
    @raw = YAML.load_file(@root.join("config.yml"))
  end

  def smartsheet
    raw.fetch("smartsheet")
  end

  def input
    raw.fetch("input")
  end

  def columns
    raw.fetch("columns")
  end

  def csv_path
    root.join(input.fetch("csv_path"))
  end

  def grouping_levels
    input.fetch("grouping_levels").map(&:to_s)
  end

  def batch_size
    smartsheet.fetch("batch_size")
  end

  def optimized_row_batches?
    smartsheet.fetch("optimized_row_batches", false)
  end

  def clean_sheet_before_load?
    smartsheet.fetch("clean_sheet_before_load")
  end

  def create_sheet_if_missing?
    smartsheet.fetch("create_sheet_if_missing")
  end

  def sheet_name
    smartsheet.fetch("sheet_name")
  end

  def base_url
    smartsheet.fetch("base_url")
  end

  def integration_source
    smartsheet.fetch("integration_source")
  end
end
