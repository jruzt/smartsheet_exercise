# frozen_string_literal: true

class OptimizedRowLoader
  def initialize(sheet_service:, row_factory:, grouping_levels:, batch_size:)
    @sheet_service = sheet_service
    @row_factory = row_factory
    @grouping_levels = grouping_levels
    @batch_size = batch_size
  end

  def load(sheet_id:, column_map:, rows:)
    counters = Hash.new(0)
    load_group_level(sheet_id, column_map, rows, @grouping_levels, nil, {}, counters)
    counters
  end

  private

  def load_group_level(sheet_id, column_map, rows, remaining_levels, parent_id, path, counters)
    if remaining_levels.empty?
      rows.each_slice(@batch_size) do |slice|
        puts "Uploading #{slice.size} account rows#{parent_id.nil? ? '' : " under parent #{parent_id}"} via optimized batch"
        payloads = slice.map { |account| @row_factory.account_row(column_map: column_map, account: account) }

        if parent_id.nil?
          @sheet_service.add_top_level_rows(sheet_id, payloads)
        else
          @sheet_service.add_child_rows(sheet_id, parent_id, payloads)
        end

        counters["account"] += slice.size
      end
      return
    end

    level = remaining_levels.first
    grouped_rows = rows.group_by { |row| row.fetch(level.to_sym) }.sort.reject { |value, _| blank?(value) }
    return if grouped_rows.empty?

    grouped_rows.each_slice(@batch_size) do |group_slice|
      puts "Creating #{group_slice.size} #{level} rows#{parent_id.nil? ? '' : " under parent #{parent_id}"} via optimized batch"

      payloads = group_slice.map do |value, _level_rows|
        @row_factory.group_row(
          column_map: column_map,
          level: level,
          value: value,
          path: path.merge(level => value),
          include_total_formula: true
        )
      end

      created_ids = if parent_id.nil?
                      @sheet_service.add_top_level_rows(sheet_id, payloads)
                    else
                      @sheet_service.add_child_rows(sheet_id, parent_id, payloads)
                    end

      group_slice.zip(created_ids).each do |(value, level_rows), row_id|
        counters[level] += 1
        load_group_level(sheet_id, column_map, level_rows, remaining_levels.drop(1), row_id, path.merge(level => value), counters)
      end
    end
  end

  def blank?(value)
    value.nil? || value.to_s.strip.empty?
  end
end
