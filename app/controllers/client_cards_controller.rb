class ClientCardsController < ApplicationController

  def new_modal
    @client_card = ClientCard.new(client_id: params[:client_id])
    respond_to :js
  end

  def edit_modal
    @client_card = ClientCard.find(params[:id])
    respond_to :js
  end

  def show_modal
    @client = Client.find(params[:client_id])
    @client_cards = @client&.client_cards
    respond_to :js
  end

  def set_main
    @client_card = ClientCard.find(params[:id])
    @client = @client_card.client
    @client_cards = @client.client_cards
    @setted = @client_card.set_main!
    respond_to :js
  end

  def preview
    @client_card = ClientCard.find(params[:id])
    respond_to :js
  end

  def get_card
    @client_card = ClientCard.find(params[:id])
  end

  def create
    @client_card = ClientCard.new(client_card_params)
    @client = @client_card.client
    @created = save_with_toastr(@client_card)

    if @created
      @client_cards = @client.client_cards
    end

    respond_to :js
  end

  def destroy
    @client_card = ClientCard.find(params[:id])
    @client = @client_card.client
    @destroyed = destroy_with_toastr(@client_card)

    if @destroyed
      @client_cards = @client.client_cards
    end

    respond_to :js
  end

  def update
    @client_card = ClientCard.find(params[:id])
    @updated = update_with_toastr(@client_card, client_card_params)
    
    respond_to :js
  end

  private

  def client_card_params
    params.require(:client_card).permit(:client_id, :client_type_id, :first_name, :last_name, :middle_name, :address, :phone, :inn, :kpp, :director_first_name, :director_last_name, :director_middle_name, :checking_account, :correspondent_account, :city, :bik)
  end

end