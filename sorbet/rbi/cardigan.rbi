# typed: strict
# frozen_string_literal: true

module Cardigan
  Node = T.type_alias { T.any(Cardigan::Element, Cardigan::Text, Cardigan::Raw, String, Integer, Float) }
  ClassArg = T.type_alias { T.nilable(T.any(String, T::Boolean, T::Array[T.nilable(T.any(String, T::Boolean))])) }
  AttrValue = T.type_alias { T.nilable(T.any(String, Symbol, Integer, Float, T::Boolean)) }
  Key = T.type_alias { T.nilable(T.any(String, Integer)) }
end
