class ClientsController < ApplicationController

  include FilteredIndex

  FILTER_KEYS = %i[q client_type_id manager_id].freeze

  def show
    @client = Client.find(params[:id])
  end

  def new_modal
    @client = Client.new
    respond_to :js
  end

  def edit_modal
    @client = Client.find(params[:id])
    respond_to :js
  end


  def create
    @client = Client.new(client_params)
    @client.manager_id = current_user.id
    @created = save_with_toastr(@client)

    @clients = Client.all if @created
    respond_to :js
  end

  def update
    @client = Client.find(params[:id])
    @updated = update_with_toastr(@client, client_params)

    @clients = Client.all if @updated
    respond_to :js
  end

  def destroy
    @client = Client.find(params[:id])
    @destroyed = destroy_with_toastr(@client)

    @clients = Client.all if @destroyed
    respond_to :js
  end

  private

  def filtered_records
    clients = Client.where(@filters.slice('manager_id'))
    cards = ClientCard.where(main: true).unscope(:order)
    if @filters['client_type_id']
      clients = clients.where(id: cards.where(client_type_id: @filters['client_type_id']).select(:client_id))
    end
    if @filters['q']
      matching = cards.where("concat_ws(' ', last_name, first_name, middle_name, phone) ILIKE ?", search_pattern)
      clients = clients.where('clients.name ILIKE ?', search_pattern).or(clients.where(id: matching.select(:client_id)))
    end
    clients
  end

  def client_params
    params.require(:client).permit(:name, :client_type_id, :first_name, :last_name, :middle_name, :address, :phone)
  end

end