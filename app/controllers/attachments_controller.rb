class AttachmentsController < ApplicationController

  def new_modal
    @attachment = Attachment.new
    @document_type = params[:document_type] || Attachment::TYPE_ALL
    @source_type = params[:source_type]
    @source_id = params[:source_id]

    @attachment.name = tm(Attachment, "document_type_name_#{@document_type}") if @document_type != Attachment::TYPE_ALL
    respond_to :js
  end

  def edit_modal
    @attachment = Attachment.find(params[:id])
    @source_type = @attachment.source_type
    @source_id = @attachment.source_id
    @document_type = @attachment.document_type
    respond_to :js
  end

  def show_modal
    @source_type = params[:source_type]
    @source_id = params[:source_id]
    @source = @source_type.constantize.find(@source_id)
    respond_to :js
  end

  def create
    @attachment = Attachment.new(attachment_params)
    @attachment.source_type = params[:source_type]
    @attachment.source_id = params[:source_id]
    @attachment.document_type = params[:document_type]
    @created = save_with_toastr(@attachment)
    respond_to :js
  end

  def update
    @attachment = Attachment.find(params[:id])
    @updated = update_with_toastr(@attachment, attachment_params)
    respond_to :js
  end

  def destroy
    @attachment = Attachment.find(params[:id])
    @destroyed = destroy_with_toastr(@attachment)
    respond_to :js
  end

  private

  def attachment_params
    params.require(:attachment).permit(:file, :comment, :name, :document_type)
  end

end