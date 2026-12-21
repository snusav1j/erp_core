Rails.application.routes.draw do
  devise_for :users,
             path: "",
             skip: [:registrations, :confirmations, :unlocks],
             path_names: {
               sign_in: 'login',
               sign_out: 'logout'
             }

  root 'application#root'

  get "redirect_to_previous_page", to: "application#redirect_to_previous_page"
  get "versions/modal", to: "versions#modal", as: :versions_modal
  
  resources :versions, only: [] do
    member do
      get :changeset
    end
  end

  resources :client_types do
    collection do
      get :new_modal
      get :edit_modal
    end
  end
  
  resources :production_areas, except: [:new, :edit, :show] do
    collection do
      patch :filter
      get :new_modal
      get :edit_modal
    end
  end

  resources :order_complexity_allocations, only: :index do
    collection do
      patch :filter
      get :move_order_estimated_date_modal
      get :preview
      patch :move_order_estimated_date
    end
  end
  
  resources :orders do
    collection do
      patch :filter
      get :new_modal
      get :edit_modal
      get :confirm_measurement
      get :confirm_calculation
      get :in_work
      get :update_attribute
      get :download_order_contract_modal
    end
    member do
      get :download_order_contract
    end
  end
    
  resources :financial_operations, only: [:index] do
    patch :filter, on: :collection
  end

  resources :financial_operation_payments, only: [:index, :show, :create, :update, :destroy] do
    collection do
      get :new_modal
      get :edit_modal
    end
  end

  resources :units do
    collection do
      get :new_modal
      get :edit_modal
    end
  end

  resources :products do
    collection do
      get :new_modal
      get :edit_modal
      get :import_modal
      post :import
    end
  end

  resources :warehouses do
    collection do
      get :new_modal
      get :edit_modal
    end
  end

  resources :warehouse_stocks do
    collection do
    end
  end

  resources :stock_movements do
    collection do
    end
  end

  resources :clients do
    collection do
      patch :filter
      get :new_modal
      get :edit_modal
    end
  end

  resources :attachments do
    collection do
      get :new_modal
      get :show_modal
      get :edit_modal
    end
  end
    
  resources :client_cards do
    collection do
      get :new_modal
      get :edit_modal
      get :show_modal
      get :get_card
      get :preview
    end
    member do
      get :set_main
    end
  end
    
  resources :tasks do
    collection do
      get :new_modal
      get :edit_modal
      get :search_options
    end

    member do
      get :assignee_modal
      get :subtasks_modal
      post :assign_assignee
      delete :destroy_assignee
      post :publish
      post :start
      post :complete
      post :return_to_work
      post :return_to_draft
      post :repeat
      post :cancel
    end
  end

  resources :users, only: [:index, :new, :create, :edit, :update, :destroy, :show] do
    collection do
      get :new_modal
      get :edit_modal
      get :search_options
    end

    member do
      patch :upload_image
      delete :destroy_image
    end
  end
  
  resources :user_settings do
    collection do
      post :set_sidebar_state
      post :set_column_visibility_block_state
      post :set_custom_fields_table_block_state
      post :update_table_per_page
    end
  end



  resources :roles do
    collection do
      get :new_modal
      get :edit_modal
    end
    member do
      patch :permissions
    end
  end

end