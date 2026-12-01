class ClientTypesController < ApplicationController

  def index
    @client_types = ClientType.all
  end

  def show
    @client_type = ClientType.find(params[:id])
  end

  def new_modal
    @client_type = ClientType.new
    respond_to :js
  end

  def edit_modal
    @client_type = ClientType.find(params[:id])
    respond_to :js
  end

  def create
    @client_type = ClientType.new(client_type_params)
    @created = save_with_toastr(@client_type)

    @client_types = ClientType if @created
    respond_to :js
  end

  def update
    @client_type = ClientType.find(params[:id])
    @updated = update_with_toastr(@client_type, client_type_params)

    @client_types = ClientType if @updated
    respond_to :js
  end

  def destroy
    @client_type = ClientType.find(params[:id])
    @destroyed = destroy_with_toastr(@client_type)

    @client_types = ClientType if @destroyed
    respond_to :js
  end

  private

  def client_type_params
    params.require(:client_type).permit(:name)
  end

end