module Storage
  class Base
    def store(id, data)
      raise NotImplementedError, "#{self.class.name} must implement #store"
    end

    def retrieve(id)
      raise NotImplementedError, "#{self.class.name} must implement #retrieve"
    end
  end
end