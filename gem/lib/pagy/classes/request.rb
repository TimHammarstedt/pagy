# frozen_string_literal: true

class Pagy
  # Decouple the request from the env, allowing non-rack apps to use pagy by passing a hash.
  # Resolve the :page and :limit options from params.
  class Request
    def initialize(options)
      @options = DEFAULT.merge(options)
      request  = @options[:request]
      @base_url, @path, params, @cookie =
        if request.is_a?(Hash)
          request.values_at(:base_url, :path, :params, :cookie)
        else
          [request.base_url, request.path, get_params(request), request.cookies['pagy']]
        end
      @params = clean_params(params).freeze
      freeze
    end

    attr_reader :base_url, :path, :params, :cookie

    def resolve_page(force_integer: true)
      root_params = @options[:root_key] ? @params[@options[:root_key]] : @params
      page        = root_params&.dig(@options[:page_key])

      if force_integer
        [page.to_s.to_i, 1].max
      elsif page.is_a?(String) && !page.empty?
        page
      end
    end

    def resolve_limit
      root_params     = @options[:root_key] ? @params[@options[:root_key]] : @params
      limit           = root_params&.dig(@options[:limit_key]).to_s.to_i.nonzero? || @options[:limit]
      max_limit       = @options[:client_max_limit] || @options[:limit]

      limit.clamp(1, max_limit)
    end

    private

    def get_params(request)
      request.GET.merge(request.POST).to_h
    end

    def clean_params(params)
      params[@options[:root_key]] = {} if @options[:root_key] && params[@options[:root_key]].is_a?(String)

      params
    end
  end
end
