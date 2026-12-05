require 'redel/parser'

module Chimp
  class Parser
    class TagMoveEvent < Exception; end
    class ReloadEvent < Exception
      attr_reader :goto # [slide, step] to return to after reloading
      def initialize(goto)
        @goto = goto
        super 'reload'
      end
    end

    class Output < ReDel::Output
      SIZE = 26 # default number of lines of a slide (including the footer), #size: overrides

      #### called by redel with the whole tree, as presenting also has to move back and forth in it
      def render(tree)
        prepare tree
        out = +''; i = 0
        while tree.length > i
          c = tree[i]
          begin
            out << dispatch(tree,i).to_s
            i += 1
          rescue NameError
            i += 1
          rescue ReDel::TagSkipError
            i = c.close + 1
          rescue TagMoveEvent => e
            i = e.message.to_i
          end
        end
        out << finish_output.to_s
      end

      #### calls the prepare methods (mP + patternname) for everything that has to be known before the output starts
      def prepare(tree)
        tree.each_with_index do |c,i|
          next unless c.is_a?(ReDel::OpenTag)
          begin
            met = method("mP" + c.type)
            case met.arity
              when 0; met.call
              when 1; met.call(c.data)
              when 2; met.call(c,tree)
              when 3; met.call(c,tree,i)
            end
          rescue NameError
          end
        end
        finish_prepare
      end
      private :prepare

      #### calls the output method for element i of the tree, raises NameError if there is none
      def dispatch(tree,i)
        c = tree[i]
        met, data = case c
          when String then [method("string"), c]
          when ReDel::OpenTag then [method("mO" + c.type), c.data]
          when ReDel::CloseTag then [method("mC" + c.type), tree[c.open].data]
        end
        case met.arity
          when 0; met.call
          when 1; met.call(data)
          when 2; met.call(c,tree)
          when 3; met.call(c,tree,i)
          when 4; met.call(c,tree,i,data)
          else
            ""
        end
      end

      #### outputs a part of the tree again (e.g. a template for every slide)
      def replay(tree,from,to)
        from.upto(to) do |i|
          begin
            dispatch(tree,i)
          rescue NameError
          end
        end
      end
    end

  end
end
