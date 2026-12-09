require 'uri'
require 'net/http'
require 'digest/md5'
require 'ox'

module EndiciaLabelServer
  # The {Connection} class acts as the main entry point to performing rate and
  # ship operations against the Endicia API.
  #
  # @author Paul Trippett
  # @abstract
  # @since 0.1.0
  # @attr [String] url The base url to use either TEST_URL or LIVE_URL
  class Connection
    include EndiciaLabelServer::Builders
    include EndiciaLabelServer::Parsers

    attr_accessor :url

    TEST_URL = 'https://elstestserver.endicia.com'
    LIVE_URL = 'https://labelserver.endicia.com'
    ROOT_PATH = '/LabelService/EwsLabelService.asmx/'

    GET_POSTAGE_LABEL_ENDPOINT = 'GetPostageLabelXML'
    REQUEST_RATE_ENDPOINT = 'CalculatePostageRateXML'
    REQUEST_RATES_ENDPOINT = 'CalculatePostageRatesXML'
    BUY_POSTAGE_ENDPOINT = 'BuyPostageXML'
    GET_USER_SIGNUP_ENDPOINT = 'GetUserSignUpXML'
    CHANGE_PASS_PHRASE_ENDPOINT = 'ChangePassPhraseXML'
    GET_ACCOUNT_STATUS_ENDPOINT = 'GetAccountStatusXML'
    GET_REFUND_ENDPOINT = 'GetRefundXML'

    DEFAULT_PARAMS = {
      test_mode: false
    }

    HEADERS = {
      'Content-Type' => 'application/x-www-form-urlencoded'
    }

    # Initializes a new {Connection} object
    #
    # @param [Hash] params The initialization options
    # @option params [Boolean] :test_mode If TEST_URL should be used for
    #   requests to the Endicia Label Server URL
    def initialize(params = {})
      params = DEFAULT_PARAMS.merge(params)
      self.url = (params[:test_mode]) ? TEST_URL : LIVE_URL
    end

    def rate(builder = nil, &block)
      builder_proxy(builder, REQUEST_RATE_ENDPOINT, PostageRateBuilder,
                    PostageRateParser, block)
    end

    def rates(builder = nil, &block)
      builder_proxy(builder, REQUEST_RATES_ENDPOINT, PostageRatesBuilder,
                    PostageRatesParser, block)
    end

    def buy_postage(builder = nil, &block)
      builder_proxy(builder, BUY_POSTAGE_ENDPOINT, BuyPostageBuilder,
                    BuyPostageParser, block)
    end

    def get_label(builder = nil, &block)
      builder_proxy(builder, GET_POSTAGE_LABEL_ENDPOINT, PostageLabelBuilder,
                    PostageLabelParser, block)
    end

    def sign_up(builder = nil, &block)
      builder_proxy(builder, GET_USER_SIGNUP_ENDPOINT, UserSignUpBuilder,
                    UserSignUpParser, block)
    end

    def change_pass_phrase(builder = nil, &block)
      builder_proxy(builder, CHANGE_PASS_PHRASE_ENDPOINT, ChangePassPhraseBuilder,
                    ChangePassPhraseParser, block)
    end

    def get_account_status(builder = nil, &block)
      builder_proxy(builder, GET_ACCOUNT_STATUS_ENDPOINT, GetAccountStatusBuilder,
                    GetAccountStatusParser, block)
    end

    def get_refund(builder = nil, &block)
      builder_proxy(builder, GET_REFUND_ENDPOINT, RefundBuilder,
                    RefundParser, block)
    end

    private

    def build_url(endpoint)
      "#{url}#{ROOT_PATH}#{endpoint}"
    end

    # One plain POST of the XML form body; Endicia answers with XML. No
    # redirects are followed and no status is raised: the parser reads the
    # ErrorMessage/Status fields out of whatever came back.
    def get_response_stream(path, body)
      response = Net::HTTP.post(URI(build_url(path)), body, HEADERS)
      StringIO.new(response.body)
    end

    def builder_proxy(builder, path, builder_type, parser, block)
      if builder.nil? && block
        builder = builder_type.new
        block.call builder
      end

      response = get_response_stream path, builder.to_http_post

      parser.new.tap do |p|
        Ox.sax_parse(p, response)
      end
    end
  end
end
