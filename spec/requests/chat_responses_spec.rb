# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'ChatResponses', type: :request do
  let(:user) { create(:user, account_type: :premium) }

  describe 'GET /chat_responses' do
    context 'when user is not authenticated' do
      it 'redirects to sign in page' do
        get chat_responses_path, params: { prompt: FFaker::Lorem.sentence }
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'when user is authenticated' do
      before do
        sign_in user
      end

      context 'with a blank prompt' do
        it 'returns unprocessable entity status' do
          get chat_responses_path, params: { prompt: '' }
          expect(response).to have_http_status(:unprocessable_content)
        end
      end

      context 'with a valid prompt' do
        let(:service_mock) { instance_double(ChatResponseService) }
        let(:prompt_text) { FFaker::Lorem.sentence }

        it 'streams chat response chunks as SSE' do
          expect(ChatResponseService).to receive(:new).with(
            user: user,
            prompt: prompt_text,
            objective: 'weight_loss'
          ).and_return(service_mock)

          expect(service_mock).to receive(:call).and_yield('Here is your recipe:').and_yield(' healthy eggs.')

          get chat_responses_path, params: { prompt: prompt_text, objective: 'weight_loss' }

          expect(response).to be_successful
          expect(response.headers['Content-Type']).to eq('text/event-stream')
          expect(response.body).to include('data: {"message":"Here is your recipe:"}')
          expect(response.body).to include('data: {"message":" healthy eggs."}')
        end

        it 'streams a localized provider rate-limit message instead of returning 500' do
          expect(ChatResponseService).to receive(:new).with(
            user: user,
            prompt: prompt_text,
            objective: 'weight_loss'
          ).and_return(service_mock)

          allow(service_mock).to receive(:call).and_raise(
            ChatResponseApiError.new(:too_many_requests)
          )

          get chat_responses_path, params: { prompt: prompt_text, objective: 'weight_loss' }

          expect(response).to be_successful
          expect(response.body).to include(I18n.t('chat.errors.too_many_requests'))
        end
      end

      it 'rejects a professional request without a valid assigned client' do
        professional = create(:user, account_type: :professional,
                                     professional_type: :nutritionist,
                                     country_code: 'BR', professional_credential: 'CRN',
                                     professional_registration_number: '123')
        sign_out user
        sign_in professional

        get chat_responses_path, params: { prompt: 'Review my client', objective: 'general_health' }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.parsed_body['error']).to include('Select an assigned client')
      end

      it 'returns a JSON reason when the rate limit is exceeded' do
        guard = instance_double(ChatAbuseGuard, validate: [nil, nil], request_allowed?: false)
        allow(ChatAbuseGuard).to receive(:new).and_return(guard)

        get chat_responses_path, params: { prompt: 'Build a weekly plan', objective: 'weight_loss' }

        expect(response).to have_http_status(:too_many_requests)
        expect(response.parsed_body['error']).to include('Too many requests')
      end

      it 'returns not found for a client that is not assigned to the professional' do
        professional = create(:user, account_type: :professional,
                                     professional_type: :nutritionist,
                                     country_code: 'BR', professional_credential: 'CRN',
                                     professional_registration_number: '123')
        unassigned_client = create(:user)
        sign_out user
        sign_in professional

        get chat_responses_path, params: {
          prompt: 'Review this client', objective: 'general_health', client_id: unassigned_client.id
        }

        expect(response).to have_http_status(:not_found)
      end

      it 'uses an assigned client as the coaching context' do
        professional = create(:user, account_type: :professional,
                                     professional_type: :nutritionist,
                                     country_code: 'BR', professional_credential: 'CRN',
                                     professional_registration_number: '123')
        client = create(:user)
        create(:professional_assignment, client: client, nutritionist: professional)
        service_mock = instance_double(ChatResponseService)
        sign_out user
        sign_in professional

        expect(ChatResponseService).to receive(:new).with(
          user: professional, prompt: 'Review this client',
          objective: 'general_health', context_user: client
        ).and_return(service_mock)
        expect(service_mock).to receive(:call).and_yield('Client-focused response')

        get chat_responses_path, params: {
          prompt: 'Review this client', objective: 'general_health', client_id: client.id
        }

        expect(response).to be_successful
        expect(response.body).to include('Client-focused response')
      end
    end
  end
end
